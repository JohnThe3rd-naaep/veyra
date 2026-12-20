import SwiftUI

struct AnimeDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var library: LibraryStore
    @EnvironmentObject private var providers: ProviderStore
    @EnvironmentObject private var downloads: DownloadManager

    @State private var media: Media
    @State private var didAttemptDetail = false
    @State private var isLoadingDetail = false
    @State private var detailError: String?
    @State private var expandedDescription = false
    @State private var webURL: WebURL?
    @State private var streamSheet: StreamSheetRequest?
    @State private var pendingPlayback: PlaybackRequest?
    @State private var playback: PlaybackRequest?

    init(media: Media) {
        _media = State(initialValue: media)
    }

    var body: some View {
        ZStack(alignment: .top) {
            VioletBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    bannerHeader
                    overviewSection
                    actionButtons

                    if detailError != nil {
                        detailErrorRow()
                    }

                    descriptionSection
                    watchSection
                    providersSection
                    episodesSection
                    moreLikeThis
                    footerNote
                }
                .padding(.bottom, 36)
            }
            .ignoresSafeArea(edges: .top)

            topBar
        }
        .toolbar(.hidden, for: .navigationBar)
        .task {
            await loadDetailIfNeeded()
        }
        .sheet(item: $webURL) { item in
            SafariView(url: item.url)
                .ignoresSafeArea()
        }
        .sheet(item: $streamSheet, onDismiss: presentPendingPlayback) { request in
            StreamSheet(
                media: media,
                initialEpisode: request.initialEpisode,
                onPlay: { playbackRequest in
                    pendingPlayback = playbackRequest
                },
                onDownload: { url, episode in
                    downloads.enqueue(
                        media: media,
                        remoteURL: url,
                        episodeNumber: episode,
                        episodeTitle: "Episode \(episode)"
                    )
                }
            )
        }
        .fullScreenCover(item: $playback) { request in
            PlayerView(request: request) { seconds, duration in
                handlePlaybackEnded(request: request, seconds: seconds, duration: duration)
            }
        }
    }

    // MARK: - Top bar

    private var topBar: some View {
        HStack {
            CircleIconButton(systemName: "chevron.left") {
                dismiss()
            }
            .accessibilityLabel("Back")
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
    }

    // MARK: - Banner

    private var bannerHeader: some View {
        ZStack(alignment: .bottomLeading) {
            Color.vBackgroundLift

            RemoteImage(url: media.bannerURL ?? media.coverURL)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            LinearGradient(
                stops: [
                    .init(color: Color.vBackground.opacity(0.25), location: 0.0),
                    .init(color: Color.vBackground.opacity(0.45), location: 0.45),
                    .init(color: Color.vBackground.opacity(0.92), location: 0.85),
                    .init(color: Color.vBackground, location: 1.0)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            HStack(alignment: .bottom, spacing: 14) {
                PosterArt(url: media.coverURL, cornerRadius: 14)
                    .frame(width: 104, height: 156)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Color.vPurple.opacity(0.35), lineWidth: 1)
                    )
                    .shadow(color: Color.vPurple.opacity(0.45), radius: 18, x: 0, y: 8)

                VStack(alignment: .leading, spacing: 6) {
                    Text(media.formatText.uppercased())
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                        .kerning(1.3)
                        .foregroundStyle(Color.vLilac)

                    Text(media.displayTitle)
                        .font(.system(size: 24, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(3)
                        .minimumScaleFactor(0.7)
                        .shadow(color: Color.vPurple.opacity(0.45), radius: 14, x: 0, y: 5)

                    if let secondary = media.secondaryTitle {
                        Text(secondary)
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundStyle(Color.vTextSecondary)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 14)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 330)
        .clipped()
    }

    // MARK: - Overview

    private var overviewSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    if let score = media.scoreText {
                        statPill(icon: "star.fill", text: score, tint: Color.vGold)
                    }
                    statPill(icon: "rectangle.stack.fill", text: media.episodesText, tint: Color.vLilac)
                    statPill(icon: "clock.fill", text: media.statusText, tint: Color.vLilac)
                    if let year = media.seasonYear {
                        statPill(icon: "calendar", text: "\(year)", tint: Color.vLilac)
                    }
                }
            }

            if let airing = media.airingLine {
                HStack(spacing: 8) {
                    Image(systemName: "dot.radiowaves.left.and.right")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Color.vLilac)
                    Text(airing)
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.vLavender)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.vPurple.opacity(0.16), in: Capsule())
                .overlay(Capsule().strokeBorder(Color.vPurple.opacity(0.35), lineWidth: 1))
            }

            if let genres = media.genres, !genres.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(genres, id: \.self) { genre in
                            Text(genre)
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundStyle(Color.vLavender)
                                .padding(.horizontal, 11)
                                .padding(.vertical, 6)
                                .background(Color.vSurface.opacity(0.9), in: Capsule())
                                .overlay(Capsule().strokeBorder(Color.vStroke, lineWidth: 1))
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 18)
    }

    private func statPill(icon: String, text: String, tint: Color) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(tint)
            Text(text)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(Color.vText)
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 7)
        .background(Color.vSurface.opacity(0.9), in: Capsule())
        .overlay(Capsule().strokeBorder(Color.vStroke, lineWidth: 1))
    }

    // MARK: - Actions

    private var actionButtons: some View {
        HStack(spacing: 10) {
            Button {
                openStreamSheet()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "play.fill")
                    Text("Watch / Stream")
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
            .buttonStyle(PrimaryGlowButtonStyle())

            Menu {
                ForEach(LibraryStatus.allCases) { status in
                    Button {
                        library.setStatus(status, for: media)
                    } label: {
                        Label(status.title, systemImage: status.systemImage)
                    }
                }
                if library.status(for: media.id) != nil {
                    Divider()
                    Button(role: .destructive) {
                        library.setStatus(nil, for: media)
                    } label: {
                        Label("Remove from Library", systemImage: "trash")
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: library.status(for: media.id)?.systemImage ?? "plus")
                    Text(library.status(for: media.id)?.title ?? "Library")
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(Color.vLavender)
                .padding(.horizontal, 14)
                .padding(.vertical, 13)
                .frame(maxWidth: .infinity)
                .background(Color.vSurface.opacity(0.95), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Color.vStrokeStrong, lineWidth: 1)
                )
            }
        }
        .padding(.horizontal, 18)
    }

    private func detailErrorRow() -> some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Color.vGold)
            Text("Couldn't load official links & recommendations.")
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.vTextSecondary)
                .lineLimit(2)
            Spacer(minLength: 0)
            Button {
                Task { await loadDetailIfNeeded(force: true) }
            } label: {
                Text("Retry")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.vLilac)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color.vSurface.opacity(0.7), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.vStroke, lineWidth: 1)
        )
        .padding(.horizontal, 18)
    }

    // MARK: - Synopsis

    private var descriptionSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("SYNOPSIS")
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .kerning(1.2)
                .foregroundStyle(Color.vTextTertiary)

            Text(media.cleanDescription)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Color.vTextSecondary)
                .lineSpacing(4)
                .lineLimit(expandedDescription ? nil : 5)
                .fixedSize(horizontal: false, vertical: true)

            if media.cleanDescription.count > 200 {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        expandedDescription.toggle()
                    }
                } label: {
                    Text(expandedDescription ? "Show less" : "Read more")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.vLilac)
                }
                .buttonStyle(.plain)
            }

            if !media.studioNames.isEmpty {
                Text("Studio  •  \(media.studioNames.joined(separator: ", "))")
                    .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.vTextTertiary)
                    .padding(.top, 2)
            }
        }
        .padding(.horizontal, 18)
    }

    // MARK: - Where to watch (official links)

    @ViewBuilder
    private var watchSection: some View {
        if isLoadingDetail && media.externalLinks == nil {
            HStack(spacing: 8) {
                ProgressView()
                    .progressViewStyle(.circular)
                    .tint(Color.vLilac)
                    .scaleEffect(0.8)
                Text("Loading official links…")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.vTextTertiary)
            }
            .padding(.horizontal, 18)
        } else if !media.sortedExternalLinks.isEmpty {
            watchLinksSection
        }
    }

    private var watchLinksSection: some View {
        let links = media.sortedExternalLinks
        return VStack(alignment: .leading, spacing: 12) {
            SectionHeader(
                title: "Where to Watch",
                subtitle: "Official links from AniList — open in Violet's browser"
            )
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(Array(links.enumerated()), id: \.offset) { _, link in
                        if let urlString = link.url, let url = URL(string: urlString) {
                            Button {
                                webURL = WebURL(url: url)
                            } label: {
                                watchLinkCard(link: link, url: url)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 2)
            }
        }
    }

    private func watchLinkCard(link: ExternalLink, url: URL) -> some View {
        let service = LinkInspector.service(for: url)
        let siteName = service?.name ?? link.site ?? url.host ?? "Open link"
        let icon = service?.systemImage ?? (link.type == "STREAMING" ? "play.rectangle.fill" : "safari.fill")

        return HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.vPurple.opacity(0.22))
                    .frame(width: 36, height: 36)
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color.vLilac)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(siteName)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.vText)
                    .lineLimit(1)
                Text(hostText(url))
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Color.vTextTertiary)
                    .lineLimit(1)
            }

            Image(systemName: "arrow.up.right")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(Color.vTextTertiary)
        }
        .padding(10)
        .frame(width: 190, alignment: .leading)
        .background(VGradient.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.vStroke, lineWidth: 1)
        )
    }

    // MARK: - Your legal providers (search shortcuts)

    @ViewBuilder
    private var providersSection: some View {
        if !providers.providers.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(
                    title: "Find on Your Providers",
                    subtitle: "Opens each site's search for this title in Violet's browser"
                )
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(providers.providers) { provider in
                            Button {
                                openProvider(provider)
                            } label: {
                                providerCard(provider)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 2)
                }
            }
        }
    }

    private var providerSearchTitle: String {
        if let english = media.title?.english, !english.isEmpty {
            return english
        }
        return media.displayTitle
    }

    private func openProvider(_ provider: LegalProvider) {
        if let url = provider.searchURL(for: providerSearchTitle) {
            webURL = WebURL(url: url)
        }
    }

    private func providerCard(_ provider: LegalProvider) -> some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.vPurple.opacity(0.22))
                    .frame(width: 36, height: 36)
                Image(systemName: provider.systemImage)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color.vLilac)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(provider.name)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.vText)
                    .lineLimit(1)
                Text("Search on \(provider.displayHost)")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Color.vTextTertiary)
                    .lineLimit(1)
            }

            Image(systemName: "arrow.up.right")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(Color.vTextTertiary)
        }
        .padding(10)
        .frame(width: 200, alignment: .leading)
        .background(VGradient.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.vPurple.opacity(0.3), lineWidth: 1)
        )
    }

    // MARK: - Episodes & streams

    private var episodesSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(
                title: "Episodes & Streams",
                subtitle: "Play or download from a direct link you're allowed to use"
            )

            GlowCard {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(VGradient.accent)
                                .frame(width: 42, height: 42)
                                .violetGlow(radius: 10, opacity: 0.5)
                            Image(systemName: "arrow.down.circle.fill")
                                .font(.system(size: 17, weight: .bold))
                                .foregroundStyle(.white)
                        }

                        VStack(alignment: .leading, spacing: 3) {
                            Text("Add a direct video link")
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .foregroundStyle(Color.vText)
                            Text("MP4, MOV or M4V to download  •  HLS (.m3u8) to stream")
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(Color.vTextTertiary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    if let progress = library.progress(for: media.id) {
                        HStack(spacing: 6) {
                            Image(systemName: "clock.fill")
                                .font(.system(size: 10, weight: .bold))
                            Text(progressLine(progress))
                                .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                        }
                        .foregroundStyle(Color.vLavender)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 7)
                        .background(Color.vPurple.opacity(0.18), in: Capsule())
                        .overlay(Capsule().strokeBorder(Color.vPurple.opacity(0.35), lineWidth: 1))
                    }

                    Button {
                        openStreamSheet()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "play.fill")
                            Text("Choose Episode & Link")
                        }
                    }
                    .buttonStyle(SecondaryButtonStyle())

                    Text("Paste a link from your own media server or another source you're authorised to use. Violet doesn't extract streams from third-party sites or bypass DRM.")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(Color.vTextTertiary)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.horizontal, 18)

            if let episodes = media.streamingEpisodes, !episodes.isEmpty {
                officialEpisodesSection(episodes)
            } else if isLoadingDetail {
                LoadingIndicator()
            }
        }
    }

    private func officialEpisodesSection(_ episodes: [StreamingEpisode]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Official episode links")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(Color.vTextSecondary)
                .padding(.horizontal, 18)

            VStack(spacing: 8) {
                ForEach(Array(episodes.enumerated()), id: \.offset) { index, episode in
                    if let urlString = episode.url, let url = URL(string: urlString) {
                        Button {
                            webURL = WebURL(url: url)
                        } label: {
                            officialEpisodeRow(index: index, episode: episode, url: url)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 18)
        }
    }

    private func officialEpisodeRow(index: Int, episode: StreamingEpisode, url: URL) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RemoteImage(url: episode.thumbnail.flatMap { URL(string: $0) })
                    .frame(width: 104, height: 60)
                LinearGradient(
                    colors: [Color.black.opacity(0.05), Color.black.opacity(0.55)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                Image(systemName: "play.fill")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 26, height: 26)
                    .background(Color.black.opacity(0.55), in: Circle())
            }
            .frame(width: 104, height: 60)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                Text(episode.title ?? "Episode \(index + 1)")
                    .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.vText)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                Text("\(episode.site ?? hostText(url))  •  Opens in browser")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Color.vTextTertiary)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)

            Image(systemName: "arrow.up.right")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(Color.vLilac)
        }
        .padding(10)
        .background(Color.vSurface.opacity(0.75), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.vStroke, lineWidth: 1)
        )
    }

    // MARK: - Recommendations

    @ViewBuilder
    private var moreLikeThis: some View {
        if !recommendedMedia.isEmpty {
            VStack(alignment: .leading, spacing: 14) {
                SectionHeader(title: "More Like This", subtitle: "AniList recommendations")
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(alignment: .top, spacing: 14) {
                        ForEach(recommendedMedia) { item in
                            NavigationLink(value: item) {
                                PosterCard(media: item, width: 124)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 2)
                }
            }
        }
    }

    private var recommendedMedia: [Media] {
        media.recommendedMedia
    }

    private var footerNote: some View {
        Text("Violet doesn't host or supply streams. Official links open in the in-app browser; playback and downloads use direct links you provide.")
            .font(.system(size: 10.5, weight: .medium))
            .foregroundStyle(Color.vTextTertiary)
            .multilineTextAlignment(.center)
            .lineSpacing(2)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 30)
            .padding(.top, 6)
    }

    // MARK: - Helpers

    private func hostText(_ url: URL) -> String {
        (url.host ?? url.absoluteString).replacingOccurrences(of: "www.", with: "")
    }

    private func progressLine(_ progress: WatchProgress) -> String {
        if progress.isFinished {
            return "Episode \(progress.episode) finished"
        }
        if progress.seconds < 1 {
            return "Episode \(progress.episode)  •  Not started"
        }
        if progress.duration > 0 {
            return "Episode \(progress.episode)  •  \(formatClock(progress.seconds)) / \(formatClock(progress.duration))"
        }
        return "Episode \(progress.episode)"
    }

    private func openStreamSheet() {
        let nextEpisode: Int
        if let existing = library.progress(for: media.id) {
            if existing.isFinished {
                nextEpisode = existing.episode + 1
            } else {
                nextEpisode = existing.episode
            }
        } else {
            nextEpisode = 1
        }

        var episode = max(nextEpisode, 1)
        if let total = media.episodes, total > 0 {
            episode = min(episode, total)
        }

        streamSheet = StreamSheetRequest(media: media, initialEpisode: episode)
    }

    private func presentPendingPlayback() {
        guard pendingPlayback != nil else { return }
        // Let the sheet finish dismissing before presenting the full-screen player.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            if let pending = pendingPlayback {
                pendingPlayback = nil
                playback = pending
            }
        }
    }

    private func handlePlaybackEnded(request: PlaybackRequest, seconds: Double, duration: Double) {
        guard let media = request.media, request.episode > 0, seconds > 1 else { return }
        library.updateProgress(media: media, episode: request.episode, seconds: seconds, duration: duration)
    }

    private func loadDetailIfNeeded(force: Bool = false) async {
        if !force && didAttemptDetail { return }
        didAttemptDetail = true
        isLoadingDetail = true
        detailError = nil

        do {
            let full = try await AniListService.shared.fetchDetail(id: media.id)
            media = full
            isLoadingDetail = false
        } catch {
            if Task.isCancelled {
                didAttemptDetail = false
                isLoadingDetail = false
                return
            }
            detailError = error.localizedDescription
            isLoadingDetail = false
        }
    }
}
