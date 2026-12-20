import SwiftUI
import AVKit
import AVFoundation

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
    let player: AVPlayer

    init(url: URL) {
        let item = AVPlayerItem(url: url)
        let player = AVPlayer(playerItem: item)
        player.automaticallyWaitsToMinimizeStalling = true
        self.player = player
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

    @StateObject private var model: PlayerModel
    @Environment(\.dismiss) private var dismiss

    init(request: PlaybackRequest, onClose: @escaping (_ seconds: Double, _ duration: Double) -> Void) {
        self.request = request
        self.onClose = onClose
        _model = StateObject(wrappedValue: PlayerModel(url: request.url))
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.black.ignoresSafeArea()

            PlayerControllerView(player: model.player)
                .ignoresSafeArea()

            HStack(spacing: 10) {
                CircleIconButton(systemName: "xmark", size: 38) {
                    dismiss()
                }
                .accessibilityLabel("Close player")

                VStack(alignment: .leading, spacing: 2) {
                    Text(request.title)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    if !request.subtitle.isEmpty {
                        Text(request.subtitle)
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .foregroundStyle(Color.vTextSecondary)
                            .lineLimit(1)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(.ultraThinMaterial, in: Capsule())

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
            .padding(.top, 8)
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
