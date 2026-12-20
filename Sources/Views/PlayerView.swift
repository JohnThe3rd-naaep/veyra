import SwiftUI
import AVKit
import AVFoundation
import Combine
import UIKit

// MARK: - Playback request

struct PlaybackRequest: Identifiable {
    let id = UUID()
    let title: String
    let subtitle: String
    let url: URL
    let isLocal: Bool
    let media: Media?
    /// Episode number; 0 for movies and for untracked direct links.
    let episode: Int
    /// Season number for TV series; nil for anime, movies and untracked links.
    let season: Int?
}

// MARK: - Player model

final class PlayerModel: ObservableObject {
    let player = AVPlayer()
    let url: URL

    /// False when the stream rejected the colour-shader video composition and fell back to the original item.
    @Published private(set) var shaderActive: Bool = false

    private var shader: VideoColorShader
    private var strength: Double
    private var usedComposition = false
    private var didFallback = false
    private var cancellables = Set<AnyCancellable>()

    init(url: URL, shader: VideoColorShader, strength: Double) {
        self.url = url
        self.shader = shader
        self.strength = strength
        player.automaticallyWaitsToMinimizeStalling = true

        let built = Self.makeItem(url: url, shader: shader, strength: strength)
        usedComposition = built.applied
        shaderActive = built.applied
        player.replaceCurrentItem(with: built.item)
        observeStatus(of: built.item)
    }

    /// Builds an AVPlayerItem and attaches the colour-shader video composition when needed.
    private static func makeItem(url: URL, shader: VideoColorShader, strength: Double) -> (item: AVPlayerItem, applied: Bool) {
        let asset = AVURLAsset(url: url)
        let item = AVPlayerItem(asset: asset)
        if let composition = VideoShaderProcessor.makeVideoComposition(shader: shader, strength: strength, for: asset) {
            item.videoComposition = composition
            return (item, true)
        }
        return (item, false)
    }

    private func observeStatus(of item: AVPlayerItem) {
        cancellables.removeAll()
        item.publisher(for: \.status)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] status in
                guard let self = self else { return }
                if status == .failed, self.usedComposition, !self.didFallback {
                    // Some streams (for example certain HLS playlists) don't accept custom video
                    // compositions. Retry once without the colour shader so playback always works.
                    self.didFallback = true
                    self.fallbackToUnfiltered()
                }
            }
            .store(in: &cancellables)
    }

    private func fallbackToUnfiltered() {
        let time = player.currentTime()
        let wasPlaying = player.rate != 0 || player.timeControlStatus == .waitingToPlayAtSpecifiedRate
        let asset = AVURLAsset(url: url)
        let item = AVPlayerItem(asset: asset)
        usedComposition = false
        shaderActive = false
        player.replaceCurrentItem(with: item)
        observeStatus(of: item)
        player.seek(to: time, toleranceBefore: .zero, toleranceAfter: .zero) { [weak self] _ in
            if wasPlaying { self?.player.play() }
        }
    }

    /// Rebuilds the item with a different colour shader (or strength) and keeps the playback position.
    func setShader(_ shader: VideoColorShader, strength: Double) {
        self.shader = shader
        self.strength = strength
        didFallback = false

        let time = player.currentTime()
        let wasPlaying = player.rate != 0 || player.timeControlStatus == .waitingToPlayAtSpecifiedRate
        let built = Self.makeItem(url: url, shader: shader, strength: strength)
        usedComposition = built.applied
        shaderActive = built.applied
        player.replaceCurrentItem(with: built.item)
        observeStatus(of: built.item)
        player.seek(to: time, toleranceBefore: .zero, toleranceAfter: .zero) { [weak self] _ in
            if wasPlaying { self?.player.play() }
        }
    }

    func play() {
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
        try? AVAudioSession.sharedInstance().setActive(true)
        player.play()
    }

    func pause() {
        player.pause()
    }

    func currentSeconds() -> Double {
        let seconds = CMTimeGetSeconds(player.currentTime())
        return seconds.isFinite ? max(seconds, 0) : 0
    }

    func duration() -> Double {
        guard let item = player.currentItem else { return 0 }
        let seconds = CMTimeGetSeconds(item.duration)
        return seconds.isFinite ? max(seconds, 0) : 0
    }
}

// MARK: - Player screen

struct PlayerView: View {
    let request: PlaybackRequest
    let onClose: (_ seconds: Double, _ duration: Double) -> Void

    @AppStorage("videoShaderID") private var videoShaderID = VideoColorShader.defaultID
    @AppStorage("videoShaderStrength") private var videoShaderStrength = 0.7

    @StateObject private var model: PlayerModel
    @Environment(\.dismiss) private var dismiss
    @State private var showShaderPanel = false
    @State private var strengthDraft: Double = 0.7

    init(request: PlaybackRequest, onClose: @escaping (_ seconds: Double, _ duration: Double) -> Void) {
        self.request = request
        self.onClose = onClose

        let defaults = UserDefaults.standard
        let shaderID = defaults.string(forKey: "videoShaderID") ?? VideoColorShader.defaultID
        let shader = VideoColorShader.shader(withID: shaderID)
        let savedStrength = defaults.object(forKey: "videoShaderStrength") as? Double ?? 0.7
        _strengthDraft = State(initialValue: savedStrength)
        _model = StateObject(wrappedValue: PlayerModel(url: request.url, shader: shader, strength: savedStrength))
    }

    private var selectedShader: VideoColorShader {
        VideoColorShader.shader(withID: videoShaderID)
    }

    private var wantsShader: Bool {
        !selectedShader.isOriginal && strengthDraft > 0.001
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.black.ignoresSafeArea()

            PlayerControllerView(player: model.player)
                .ignoresSafeArea()

            topOverlay

            if showShaderPanel {
                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    shaderPanel
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 24)
            }
        }
        .background(Color.black)
        .preferredColorScheme(.dark)
        .onAppear {
            model.play()
        }
        .onDisappear {
            model.pause()
            onClose(model.currentSeconds(), model.duration())
        }
    }

    // MARK: Top overlay

    private var topOverlay: some View {
        HStack(spacing: 10) {
            CircleIconButton(systemName: "xmark", size: 38) {
                dismiss()
            }
            .accessibilityLabel("Close player")

            VStack(alignment: .leading, spacing: 2) {
                Text(request.title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                if !request.subtitle.isEmpty {
                    Text(request.subtitle)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Color.vTextSecondary)
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(Color.black.opacity(0.55), in: Capsule())
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.10), lineWidth: 1))

            Spacer(minLength: 0)

            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    showShaderPanel.toggle()
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "camera.filters")
                        .font(.system(size: 12, weight: .bold))
                    Text(shaderButtonTitle)
                        .font(.system(size: 11, weight: .bold))
                        .lineLimit(1)
                }
                .foregroundStyle(showShaderPanel ? Color.white : Color.vLavender)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(showShaderPanel ? Color.vPurple : Color.black.opacity(0.55), in: Capsule())
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.14), lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Colour shader")
        }
        .padding(.horizontal, 14)
        .padding(.top, 8)
    }

    private var shaderButtonTitle: String {
        if selectedShader.isOriginal {
            return "Shader"
        }
        return "\(selectedShader.name) \(Int((strengthDraft * 100).rounded()))%"
    }

    // MARK: Colour shader panel

    private var shaderPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Colour Shader")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Color.vText)
                    Text(selectedShader.subtitle)
                        .font(.system(size: 11, weight: .regular))
                        .foregroundStyle(Color.vTextSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Text(selectedShader.name)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Color.vLilac)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(Color.vPurple.opacity(0.20), in: Capsule())
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(VideoColorShader.presets) { preset in
                        Button {
                            selectShader(preset)
                        } label: {
                            Chip(title: preset.name, isSelected: videoShaderID == preset.id)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 2)
            }

            HStack(spacing: 10) {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Color.vLilac)
                Slider(value: $strengthDraft, in: 0...1, onEditingChanged: { editing in
                    if !editing { applyShader() }
                })
                .tint(Color.vPurple)
                .disabled(selectedShader.isOriginal)
                .opacity(selectedShader.isOriginal ? 0.4 : 1)
                .onChange(of: strengthDraft) { _, newValue in
                    videoShaderStrength = newValue
                }
                Text("\(Int((strengthDraft * 100).rounded()))%")
                    .font(.system(size: 11, weight: .bold).monospacedDigit())
                    .foregroundStyle(Color.vLavender)
                    .frame(width: 38, alignment: .trailing)
            }

            if wantsShader && !model.shaderActive {
                Text("This stream couldn't be processed with the colour shader, so it's playing with its original colours.")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(Color.vGold)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .background(Color(hex: 0x0D0C13).opacity(0.96), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.5), radius: 24, x: 0, y: 10)
    }

    private func selectShader(_ preset: VideoColorShader) {
        videoShaderID = preset.id
        strengthDraft = videoShaderStrength
        applyShader()
    }

    private func applyShader() {
        let shader = VideoColorShader.shader(withID: videoShaderID)
        videoShaderStrength = strengthDraft
        model.setShader(shader, strength: strengthDraft)
    }
}

// MARK: - AVPlayerViewController wrapper

struct PlayerControllerView: UIViewControllerRepresentable {
    let player: AVPlayer

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let controller = AVPlayerViewController()
        controller.player = player
        controller.showsPlaybackControls = true
        controller.videoGravity = .resizeAspect
        controller.allowsPictureInPicturePlayback = true
        controller.entersFullScreenWhenPlaybackBegins = false
        controller.exitsFullScreenWhenPlaybackEnds = false
        controller.updatesNowPlayingInfoCenter = true
        return controller
    }

    func updateUIViewController(_ uiViewController: AVPlayerViewController, context: Context) {
        if uiViewController.player !== player {
            uiViewController.player = player
        }
    }
}
