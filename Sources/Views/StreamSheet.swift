import SwiftUI
import UIKit

struct StreamSheetRequest: Identifiable {
    let id = UUID()
    let media: Media
    let initialEpisode: Int
}

/// Lets the user pick an episode and paste a direct video link they're allowed to use.
/// Violet plays the link as-is; it never resolves or extracts streams from other pages.
struct StreamSheet: View {
    let media: Media
    let onPlay: (PlaybackRequest) -> Void
    let onDownload: (URL, Int) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var episode: Int
    @State private var urlText = ""
    @State private var note: String?
    @State private var isError = false
    @State private var lastDownloadKey: String?

    init(
        media: Media,
        initialEpisode: Int,
        onPlay: @escaping (PlaybackRequest) -> Void,
        onDownload: @escaping (URL, Int) -> Void
    ) {
        self.media = media
        self.onPlay = onPlay
        self.onDownload = onDownload
        _episode = State(initialValue: max(initialEpisode, 1))
    }

    // MARK: Derived

    private var totalEpisodes: Int? {
        if let count = media.episodes, count > 0 { return count }
        if let next = media.nextAiringEpisode?.episode, next > 1 { return next - 1 }
        return nil
    }

    private var inspection: (url: URL?, inspection: LinkInspection) {
        LinkInspector.inspect(urlText)
    }

    private var detectedURL: URL? {
        inspection.url
    }

    private var detectedKind: DirectMediaKind? {
        if case .directMedia(let kind, _) = inspection.inspection { return kind }
        return nil
    }

    private var detectedExtension: String? {
        if case .directMedia(_, let ext) = inspection.inspection { return ext }
        return nil
    }

    private var canIncreaseEpisode: Bool {
        if let total = totalEpisodes {
            return episode < total
        }
        return true
    }

    // MARK: Body

    var body: some View {
        ZStack {
            VioletBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    sheetHeader
                    episodeCard
                    linkCard

                    if let note = note {
                        noteBanner(note)
                    }

                    actionButtons
                    footnote
                }
                .padding(18)
                .padding(.bottom, 12)
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Color.vBackground)
        .preferredColorScheme(.dark)
    }

    private var sheetHeader: some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(VGradient.accent)
                    .frame(width: 44, height: 44)
                    .violetGlow(radius: 12, opacity: 0.5)
                Image(systemName: "play.fill")
                    .font(.system(size: 16, weight: .black))
                    .foregroundStyle(.white)
                    .offset(x: 1)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text("Watch or Download")
                    .font(.system(size: 20, weight: .black, design: .rounded))
                    .foregroundStyle(Color.vText)
                Text(media.displayTitle)
                    .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.vTextSecondary)
                    .lineLimit(2)
            }

            Spacer(minLength: 0)

            CircleIconButton(systemName: "xmark", size: 34) {
                dismiss()
            }
            .accessibilityLabel("Close")
        }
    }

    // MARK: Episode

    private var episodeCard: some View {
        GlowCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                Text("EPISODE")
                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                    .kerning(1.1)
                    .foregroundStyle(Color.vTextTertiary)

                HStack(spacing: 12) {
                    stepButton(icon: "minus", enabled: episode > 1) {
                        changeEpisode(-1)
                    }

                    TextField("", value: $episode, format: .number)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.center)
                        .font(.system(size: 26, weight: .black, design: .rounded))
                        .foregroundStyle(Color.vText)
                        .frame(width: 68, height: 46)
                        .background(Color.vBackgroundLift.opacity(0.7), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(Color.vStroke, lineWidth: 1)
                        )
                        .onChange(of: episode) { _, newValue in
                            let clamped = clampEpisode(newValue)
                            if clamped != newValue {
                                episode = clamped
                            } else {
                                note = nil
                                isError = false
                                lastDownloadKey = nil
                            }
                        }

                    stepButton(icon: "plus", enabled: canIncreaseEpisode) {
                        changeEpisode(1)
                    }

                    Spacer(minLength: 0)

                    if let total = totalEpisodes {
                        Text("of \(total)")
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundStyle(Color.vTextTertiary)
                    }
                }
            }
        }
    }

    private func stepButton(icon: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(Color.vLavender)
                .frame(width: 42, height: 42)
                .background(Color.vPurple.opacity(0.22), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Color.vStrokeStrong, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.4)
    }

    // MARK: Link

    private var linkCard: some View {
        GlowCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("DIRECT VIDEO LINK")
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .kerning(1.1)
                        .foregroundStyle(Color.vTextTertiary)

                    Spacer()

                    Button {
                        pasteLink()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "doc.on.clipboard")
                            Text("Paste")
                        }
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.vLilac)
                    }
                    .buttonStyle(.plain)
                }

                TextField(
                    "",
                    text: $urlText,
                    prompt: Text("https://your-server.example/episode.mp4").foregroundColor(Color.vTextTertiary),
                    axis: .vertical
                )
                .lineLimit(2...4)
                .font(.system(size: 13, weight: .medium, design: .monospaced))
                .foregroundStyle(Color.vText)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .keyboardType(.URL)
                .padding(12)
                .background(Color.vBackgroundLift.opacity(0.8), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Color.vStrokeStrong, lineWidth: 1)
                )
                .onChange(of: urlText) { _, _ in
                    note = nil
                    isError = false
                    lastDownloadKey = nil
                }

                previewRow
            }
        }
    }

    @ViewBuilder
    private var previewRow: some View {
        let trimmed = urlText.trimmingCharacters(in: .whitespacesAndNewlines)

        if trimmed.isEmpty {
            Text("Paste an MP4, MOV or M4V file to download, or an HLS .m3u8 playlist to stream.")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color.vTextTertiary)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
        } else {
            switch inspection.inspection {
            case .directMedia(let kind, let ext):
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: kind == .hls ? "dot.radiowaves.left.and.right" : "film.fill")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color.vSuccess)
                        .padding(.top, 1)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(kind.title)  •  .\(ext)")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.vText)
                        Text(
                            kind.canDownload
                                ? "Ready to stream or download."
                                : "Ready to stream. HLS playlists can't be saved as a single file — use a direct MP4, MOV or M4V to download."
                        )
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(Color.vTextTertiary)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }

            case .legalService(let service):
                infoRow(
                    icon: "safari.fill",
                    tint: Color.vGold,
                    title: "\(service.name) page, not a video file",
                    message: "Use the Where to Watch links on the anime page to open \(service.name) in the browser. Streams from subscription services can't be played or downloaded here."
                )

            case .webPage:
                infoRow(
                    icon: "exclamationmark.triangle.fill",
                    tint: Color.vGold,
                    title: "Not a direct video link",
                    message: "Use a URL that points straight at an .mp4, .mov, .m4v or .m3u8 file, such as a link from your own media server."
                )

            case .invalid:
                infoRow(
                    icon: "exclamationmark.triangle.fill",
                    tint: Color.vDanger,
                    title: "Invalid link",
                    message: "Check the address and try again — it should start with http:// or https://."
                )
            }
        }
    }

    private func infoRow(icon: String, tint: Color, title: String, message: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(tint)
                .padding(.top, 1)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.vText)
                Text(message)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(Color.vTextTertiary)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: Note / actions

    private func noteBanner(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: isError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(isError ? Color.vDanger : Color.vSuccess)
            Text(text)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(isError ? Color.vDanger : Color.vText)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            (isError ? Color.vDanger : Color.vSuccess).opacity(0.12),
            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
        )
    }

    private var actionButtons: some View {
        VStack(spacing: 10) {
            Button {
                playNow()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "play.fill")
                    Text("Play Now")
                }
            }
            .buttonStyle(PrimaryGlowButtonStyle())
            .disabled(detectedKind == nil)
            .opacity(detectedKind == nil ? 0.45 : 1)

            Button {
                downloadNow()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.down.circle.fill")
                    Text("Download Episode \(episode)")
                }
            }
            .buttonStyle(SecondaryButtonStyle())
            .disabled(!(detectedKind?.canDownload ?? false))
            .opacity((detectedKind?.canDownload ?? false) ? 1 : 0.45)
        }
    }

    private var footnote: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "hand.raised.fill")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(Color.vLilac)
                .padding(.top, 1)
            Text("Only play or download content you have the right to access. Violet doesn't scrape streaming sites, bypass DRM, or supply streams — it plays the direct link you paste.")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color.vTextTertiary)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 4)
    }

    // MARK: Logic

    private func clampEpisode(_ value: Int) -> Int {
        let lower = max(value, 1)
        if let total = totalEpisodes {
            return min(lower, max(total, 1))
        }
        return min(lower, 9999)
    }

    private func changeEpisode(_ delta: Int) {
        episode = clampEpisode(episode + delta)
        note = nil
        isError = false
        lastDownloadKey = nil
    }

    private func setNote(_ text: String, error: Bool) {
        note = text
        isError = error
    }

    private func pasteLink() {
        if let text = UIPasteboard.general.string, !text.isEmpty {
            urlText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        } else {
            setNote("Your clipboard is empty.", error: true)
        }
    }

    private func playNow() {
        guard let url = detectedURL, detectedKind != nil else {
            setNote("Paste a direct video link first (.mp4, .mov, .m4v or .m3u8). Web pages and streaming-service links can't be played here — use Find on Your Providers or Where to Watch to open them in the browser.", error: true)
            return
        }

        note = nil
        var subtitle = "Episode \(episode)"
        if let ext = detectedExtension {
            subtitle += "  •  .\(ext)"
        }

        let request = PlaybackRequest(
            title: media.displayTitle,
            subtitle: subtitle,
            url: url,
            isLocal: false,
            media: media,
            episode: episode
        )
        onPlay(request)
        dismiss()
    }

    private func downloadNow() {
        guard let url = detectedURL, let kind = detectedKind else {
            setNote("Paste a direct video link first.", error: true)
            return
        }

        guard kind.canDownload else {
            setNote("HLS playlists (.m3u8) can be streamed here but not downloaded as a single file. Use a direct MP4, MOV or M4V link to download.", error: true)
            return
        }

        let key = "\(url.absoluteString)|\(episode)"
        if lastDownloadKey == key {
            setNote("Episode \(episode) from this link is already in your Downloads queue.", error: false)
            return
        }

        lastDownloadKey = key
        onDownload(url, episode)
        setNote("Episode \(episode) was added to Downloads. You can close this sheet and track it in the Downloads tab.", error: false)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }
}
