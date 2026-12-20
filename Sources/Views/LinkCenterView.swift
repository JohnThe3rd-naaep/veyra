import SwiftUI
import UIKit

private struct LinkOutcome {
    let url: URL
    let inspection: LinkInspection
    let customProvider: LegalProvider?
}

/// The "Open a Link" feature.
/// - Recognised legal streaming services open in an in-app browser.
/// - Direct video links (MP4/MOV/M4V/M3U8) can be played, and progressive files downloaded.
/// - Veyra never scrapes pages or extracts streams from third-party sites.
struct LinkCenterView: View {
    @EnvironmentObject private var downloads: DownloadManager
    @EnvironmentObject private var providers: ProviderStore

    @State private var input = ""
    @State private var outcome: LinkOutcome?
    @State private var validationMessage: String?
    @State private var downloadMessage: String?
    @State private var webURL: WebURL?
    @State private var playback: PlaybackRequest?

    private let siteColumns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10)
    ]

    private var inputBinding: Binding<String> {
        Binding(
            get: { input },
            set: { newValue in
                input = newValue
                validationMessage = nil
                downloadMessage = nil
                outcome = nil
            }
        )
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                introCard
                inputCard

                if let outcome = outcome {
                    resultCard(outcome)
                }

                supportedSites
                disclaimer
            }
            .padding(.horizontal, 18)
            .padding(.top, 16)
            .padding(.bottom, 28)
        }
        .sheet(item: $webURL) { item in
            SafariView(url: item.url)
                .ignoresSafeArea()
        }
        .fullScreenCover(item: $playback) { request in
            PlayerView(request: request) { _, _ in }
        }
    }

    // MARK: Intro

    private var introCard: some View {
        GlowCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    ZStack {
                        Circle()
                            .fill(VGradient.accent)
                            .frame(width: 34, height: 34)
                            .violetGlow(radius: 10, opacity: 0.5)
                        Image(systemName: "link")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.white)
                    }
                    Text("Open a website or stream link")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.vText)
                }

                Text("Paste a link from a legal streaming service and Veyra opens it in a secure in-app browser. Paste a direct video link you're allowed to use — your own server, a public-domain or Creative Commons file — and Veyra plays or downloads it.")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(Color.vTextSecondary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 6) {
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 10, weight: .bold))
                    Text("No scraping, no DRM bypassing, no stream ripping.")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                }
                .foregroundStyle(Color.vLilac)
            }
        }
    }

    // MARK: Input

    private var inputCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("LINK")
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .kerning(1.2)
                .foregroundStyle(Color.vTextTertiary)

            HStack(spacing: 10) {
                Image(systemName: "globe")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.vLilac)

                TextField(
                    "",
                    text: inputBinding,
                    prompt: Text("https://… or a direct .mp4 / .m3u8 link").foregroundColor(Color.vTextTertiary)
                )
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(Color.vText)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .keyboardType(.URL)
                .submitLabel(.go)
                .onSubmit {
                    checkLink()
                }

                if !input.isEmpty {
                    Button {
                        input = ""
                        outcome = nil
                        validationMessage = nil
                        downloadMessage = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(Color.vTextTertiary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Clear link")
                }

                Button {
                    pasteFromClipboard()
                } label: {
                    Image(systemName: "doc.on.clipboard")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.vLavender)
                        .frame(width: 34, height: 34)
                        .background(Color.vPurple.opacity(0.22), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Paste from clipboard")
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Color.vBackgroundLift.opacity(0.8), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Color.vStrokeStrong, lineWidth: 1)
            )

            if let validationMessage = validationMessage {
                Text(validationMessage)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.vDanger)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Button {
                checkLink()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "wand.and.stars")
                    Text("Check Link")
                }
            }
            .buttonStyle(PrimaryGlowButtonStyle())
            .disabled(input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .opacity(input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.45 : 1)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(VGradient.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(Color.vStroke, lineWidth: 1)
        )
    }

    // MARK: Result

    @ViewBuilder
    private func resultCard(_ outcome: LinkOutcome) -> some View {
        GlowCard {
            VStack(alignment: .leading, spacing: 12) {
                switch outcome.inspection {
                case .legalService(let service):
                    resultHeader(
                        icon: service.systemImage,
                        title: service.name,
                        subtitle: "\(service.tagline)  •  \(hostText(outcome.url))",
                        tint: Color.vLilac
                    )

                    bodyText("This is a recognised legal streaming service. Veyra opens the link in its in-app browser so you can watch on \(service.name)'s own site with your own account. Veyra doesn't extract streams, sign in for you, or download from \(service.name).")

                    Button {
                        webURL = WebURL(url: outcome.url)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "safari.fill")
                            Text("Open in Veyra Browser")
                        }
                    }
                    .buttonStyle(PrimaryGlowButtonStyle())

                    Button {
                        UIApplication.shared.open(outcome.url)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "arrow.up.right.square")
                            Text("Open in Default Browser")
                        }
                    }
                    .buttonStyle(SecondaryButtonStyle())

                case .directMedia(let kind, let ext):
                    resultHeader(
                        icon: kind == .hls ? "dot.radiowaves.left.and.right" : "film.fill",
                        title: "\(kind.title) detected",
                        subtitle: ".\(ext)  •  \(hostText(outcome.url))",
                        tint: Color.vSuccess
                    )

                    bodyText(directMediaMessage(kind))

                    Button {
                        play(outcome.url, kind: kind, ext: ext)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "play.fill")
                            Text("Play Now")
                        }
                    }
                    .buttonStyle(PrimaryGlowButtonStyle())

                    if kind.canDownload {
                        Button {
                            download(outcome.url, kind: kind)
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "arrow.down.circle.fill")
                                Text("Download File")
                            }
                        }
                        .buttonStyle(SecondaryButtonStyle())
                    }

                    if let downloadMessage = downloadMessage {
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(Color.vSuccess)
                            Text(downloadMessage)
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundStyle(Color.vText)
                                .lineSpacing(2)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.vSuccess.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }

                case .webPage:
                    if let provider = outcome.customProvider {
                        resultHeader(
                            icon: provider.systemImage,
                            title: provider.name,
                            subtitle: "Saved provider  •  \(hostText(outcome.url))",
                            tint: Color.vLilac
                        )

                        bodyText("This link is on \(provider.name), one of your saved legal providers. Veyra opens it in its in-app browser — it doesn't scrape the page or extract streams from it. For a direct video file, paste a link that ends in .mp4, .m4v, .mov or .m3u8.")
                    } else {
                        resultHeader(
                            icon: "safari.fill",
                            title: "Web page",
                            subtitle: hostText(outcome.url),
                            tint: Color.vLilac
                        )

                        bodyText("Veyra can open this page in its in-app browser. If it's a legal streaming service, check the supported list below — if you meant to play a video file, paste a link that ends in .mp4, .m4v, .mov or .m3u8. Veyra doesn't pull streams out of arbitrary web pages.")
                    }

                    Button {
                        webURL = WebURL(url: outcome.url)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "safari.fill")
                            Text("Open in Veyra Browser")
                        }
                    }
                    .buttonStyle(PrimaryGlowButtonStyle())

                    Button {
                        UIApplication.shared.open(outcome.url)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "arrow.up.right.square")
                            Text("Open in Default Browser")
                        }
                    }
                    .buttonStyle(SecondaryButtonStyle())

                case .invalid:
                    resultHeader(
                        icon: "exclamationmark.triangle.fill",
                        title: "Invalid link",
                        subtitle: "Check the address and try again",
                        tint: Color.vDanger
                    )
                }
            }
        }
    }

    private func resultHeader(icon: String, title: String, subtitle: String, tint: Color) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(tint.opacity(0.18))
                    .frame(width: 44, height: 44)
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(tint)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.vText)
                Text(subtitle)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.vTextTertiary)
                    .lineLimit(2)
            }
            Spacer(minLength: 0)
        }
    }

    private func bodyText(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12.5, weight: .medium))
            .foregroundStyle(Color.vTextSecondary)
            .lineSpacing(3)
            .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: Supported sites

    private var supportedSites: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Supported legal sites")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.vText)
                Text("Recognised automatically and opened in Veyra's in-app browser.")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.vTextTertiary)
            }

            LazyVGrid(columns: siteColumns, spacing: 10) {
                ForEach(LinkInspector.legalServices) { service in
                    HStack(spacing: 10) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .fill(Color.vPurple.opacity(0.22))
                                .frame(width: 32, height: 32)
                            Image(systemName: service.systemImage)
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(Color.vLilac)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(service.name)
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundStyle(Color.vText)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            Text(service.tagline)
                                .font(.system(size: 9.5, weight: .medium))
                                .foregroundStyle(Color.vTextTertiary)
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, minHeight: 58, alignment: .leading)
                    .background(Color.vSurface.opacity(0.7), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Color.vStroke, lineWidth: 1)
                    )
                }
            }
        }
    }

    private var disclaimer: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "hand.raised.fill")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(Color.vLilac)
                .padding(.top, 1)
            Text("Veyra only opens supported streaming services in a browser and only plays or downloads direct links you provide. It doesn't bypass DRM, scrape pages, or extract media from third-party sites.")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color.vTextTertiary)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 4)
    }

    // MARK: Actions

    private func checkLink() {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            validationMessage = "Paste a link first."
            return
        }

        let (url, inspection) = LinkInspector.inspect(trimmed)
        guard let url = url else {
            validationMessage = "That doesn't look like a valid web address. Try something like https://example.com or a direct .mp4 link."
            outcome = nil
            return
        }

        validationMessage = nil
        downloadMessage = nil

        var customProvider: LegalProvider? = nil
        if case .webPage = inspection {
            customProvider = providers.provider(matching: url)
        }

        outcome = LinkOutcome(url: url, inspection: inspection, customProvider: customProvider)
    }

    private func pasteFromClipboard() {
        if let text = UIPasteboard.general.string, !text.isEmpty {
            input = text.trimmingCharacters(in: .whitespacesAndNewlines)
            outcome = nil
            validationMessage = nil
            downloadMessage = nil
        } else {
            validationMessage = "Your clipboard is empty."
        }
    }

    private func play(_ url: URL, kind: DirectMediaKind, ext: String) {
        downloadMessage = nil
        playback = PlaybackRequest(
            title: "Linked video",
            subtitle: "\(kind.title)  •  .\(ext)  •  \(hostText(url))",
            url: url,
            isLocal: false,
            media: nil,
            episode: 0,
            season: nil
        )
    }

    private func download(_ url: URL, kind: DirectMediaKind) {
        guard kind.canDownload else { return }
        let rawName = url.deletingPathExtension().lastPathComponent.removingPercentEncoding ?? ""
        let title = rawName.isEmpty ? "Linked video" : rawName
        downloads.enqueue(
            media: nil,
            linkTitle: title,
            remoteURL: url,
            episodeNumber: 0,
            episodeTitle: hostText(url)
        )
        downloadMessage = "Added to Downloads. Track progress, pause or resume it, and play it offline from the Downloads tab."
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    private func directMediaMessage(_ kind: DirectMediaKind) -> String {
        switch kind {
        case .hls:
            return "This link points to an HLS playlist. Veyra can stream it with the built-in player, but HLS isn't a single file, so it can't be saved to Downloads."
        case .progressive:
            return "This link points straight at a video file. Play it now, or save it to the Downloads tab for offline viewing. Only download content you're allowed to keep."
        }
    }

    private func hostText(_ url: URL) -> String {
        (url.host ?? url.absoluteString).replacingOccurrences(of: "www.", with: "")
    }
}
