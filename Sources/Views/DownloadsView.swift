import SwiftUI

struct DownloadsView: View {
    @EnvironmentObject private var downloads: DownloadManager
    @EnvironmentObject private var appState: AppState

    @State private var filter: DownloadFilter = .all
    @State private var playback: PlaybackRequest?
    @State private var confirmClearCompleted = false

    enum DownloadFilter: String, CaseIterable, Identifiable {
        case all = "All"
        case active = "Active"
        case done = "Done"

        var id: String { rawValue }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                VeyraBackground()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        ScreenHeader(title: "Downloads", subtitle: subtitle)

                        VStack(alignment: .leading, spacing: 16) {
                            storageCard
                            filterRow
                            content
                            footnote
                        }
                        .padding(.horizontal, 18)
                    }
                    .padding(.bottom, 28)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .fullScreenCover(item: $playback) { request in
            PlayerView(request: request) { _, _ in }
        }
        .confirmationDialog(
            "Clear completed downloads?",
            isPresented: $confirmClearCompleted,
            titleVisibility: .visible
        ) {
            Button("Clear \(downloads.completedCount) Completed", role: .destructive) {
                downloads.clearCompleted()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This deletes the saved video files from this device.")
        }
    }

    // MARK: - Header pieces

    private var subtitle: String {
        if downloads.items.isEmpty {
            return "Save videos for offline viewing"
        }
        return "\(downloads.completedCount) saved  •  \(downloads.activeCount) active"
    }

    private var storageCard: some View {
        GlowCard(padding: 16) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [Color.vPurple.opacity(0.45), Color.clear],
                                center: .center,
                                startRadius: 2,
                                endRadius: 34
                            )
                        )
                        .frame(width: 58, height: 58)
                    Image(systemName: "internaldrive.fill")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(Color.vLilac)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("ON THIS DEVICE")
                        .font(.system(size: 10.5, weight: .heavy, design: .rounded))
                        .kerning(1.1)
                        .foregroundStyle(Color.vTextTertiary)
                    Text(ByteCountFormatter.string(fromByteCount: downloads.totalBytesOnDisk, countStyle: .file))
                        .font(.system(size: 20, weight: .black, design: .rounded))
                        .foregroundStyle(Color.vText)
                    Text("\(downloads.items.count) item\(downloads.items.count == 1 ? "" : "s") in Downloads")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Color.vTextSecondary)
                }

                Spacer(minLength: 0)

                if downloads.completedCount > 0 {
                    Button {
                        confirmClearCompleted = true
                    } label: {
                        Text("Clear done")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.vLavender)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(Color.vPurple.opacity(0.22), in: Capsule())
                            .overlay(Capsule().strokeBorder(Color.vStrokeStrong, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var filterRow: some View {
        HStack(spacing: 8) {
            filterButton(.all, icon: "square.grid.2x2.fill")
            filterButton(.active, icon: "arrow.down.circle.fill")
            filterButton(.done, icon: "checkmark.circle.fill")
            Spacer(minLength: 0)
        }
    }

    private func filterButton(_ value: DownloadFilter, icon: String) -> some View {
        Button {
            filter = value
        } label: {
            Chip(title: value.rawValue, isSelected: filter == value, icon: icon)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Content

    private var filteredItems: [DownloadItem] {
        let base: [DownloadItem]
        switch filter {
        case .all:
            base = downloads.items
        case .active:
            base = downloads.items.filter {
                $0.state == .downloading || $0.state == .queued || $0.state == .paused || $0.state == .failed
            }
        case .done:
            base = downloads.items.filter { $0.state == .completed }
        }
        return base.sorted { lhs, rhs in
            let lhsDone = lhs.state == .completed
            let rhsDone = rhs.state == .completed
            if lhsDone != rhsDone { return !lhsDone }
            return lhs.createdAt > rhs.createdAt
        }
    }

    @ViewBuilder
    private var content: some View {
        if downloads.items.isEmpty {
            EmptyStateView(
                icon: "arrow.down.circle",
                title: "Nothing downloaded yet",
                message: "Open an anime, movie or series, tap Watch / Stream (or Choose Link), and paste a direct MP4, MOV or M4V link you're allowed to download. Saved files show up here for offline playback.",
                actionTitle: "Browse Titles",
                action: { appState.openAnimeSearch() }
            )
        } else if filteredItems.isEmpty {
            EmptyStateView(
                icon: "tray",
                title: "Nothing here",
                message: filter == .done ? "Completed downloads will appear here." : "No active downloads right now."
            )
        } else {
            LazyVStack(spacing: 12) {
                ForEach(filteredItems) { item in
                    DownloadRow(
                        item: item,
                        coverURL: item.coverURL?.asURL,
                        isPlayable: item.state == .completed && downloads.fileExists(for: item),
                        onPlay: { play(item) },
                        onPause: { downloads.pause(item.id) },
                        onResume: { downloads.resume(item.id) },
                        onDelete: { downloads.delete(item.id) }
                    )
                }
            }
        }
    }

    private var footnote: some View {
        Text("Downloads are saved from direct video links you provide. Veyra doesn't rip streams from streaming services.")
            .font(.system(size: 10.5, weight: .medium))
            .foregroundStyle(Color.vTextTertiary)
            .multilineTextAlignment(.center)
            .lineSpacing(2)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 10)
            .padding(.top, 4)
    }

    private func play(_ item: DownloadItem) {
        guard downloads.fileExists(for: item) else { return }
        let url = downloads.localURL(for: item)
        let subtitle: String
        if item.episodeNumber > 0 {
            if let season = item.seasonNumber, season > 0 {
                subtitle = "S\(season) E\(item.episodeNumber)  •  Downloaded"
            } else {
                subtitle = "Episode \(item.episodeNumber)  •  Downloaded"
            }
        } else if item.isMovie == true {
            subtitle = "Movie  •  Downloaded"
        } else {
            subtitle = "Downloaded video"
        }

        playback = PlaybackRequest(
            title: item.animeTitle,
            subtitle: subtitle,
            url: url,
            isLocal: true,
            media: nil,
            episode: item.episodeNumber,
            season: item.seasonNumber
        )
    }
}

// MARK: - Row

private struct DownloadRow: View {
    let item: DownloadItem
    let coverURL: URL?
    let isPlayable: Bool
    let onPlay: () -> Void
    let onPause: () -> Void
    let onResume: () -> Void
    let onDelete: () -> Void

    private var hostText: String {
        (item.remoteURL.host ?? "Direct link").replacingOccurrences(of: "www.", with: "")
    }

    private var subtitleText: String {
        if item.episodeNumber > 0 {
            if let season = item.seasonNumber, season > 0 {
                return "S\(season) E\(item.episodeNumber)  •  \(hostText)"
            }
            return "Episode \(item.episodeNumber)  •  \(hostText)"
        }
        if item.isMovie == true {
            return "Movie  •  \(hostText)"
        }
        return "Linked video  •  \(hostText)"
    }

    private var percentText: String {
        let value = Int((min(max(item.progress, 0), 1) * 100).rounded())
        return "\(value)%"
    }

    private var sizeText: String {
        ByteCountFormatter.string(fromByteCount: item.bytesReceived, countStyle: .file)
    }

    private var primaryIcon: String {
        switch item.state {
        case .completed: return "play.fill"
        case .downloading, .queued: return "arrow.down"
        case .paused: return "play.fill"
        case .failed: return "arrow.clockwise"
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            thumbnailButton

            VStack(alignment: .leading, spacing: 7) {
                titleRow
                statusContent
            }
        }
        .padding(12)
        .background(VGradient.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.vStroke, lineWidth: 1)
        )
    }

    private var thumbnailButton: some View {
        Button(action: onPlay) {
            ZStack {
                Color.vSurface
                RemoteImage(url: coverURL)
                    .frame(width: 58, height: 84)
                LinearGradient(
                    colors: [Color.black.opacity(0.05), Color.black.opacity(0.65)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                Image(systemName: primaryIcon)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 30, height: 30)
                    .background(Color.vPurple.opacity(0.8), in: Circle())
            }
            .frame(width: 58, height: 84)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .disabled(!isPlayable)
        .accessibilityLabel(isPlayable ? "Play download" : item.state.title)
    }

    private var titleRow: some View {
        HStack(alignment: .top, spacing: 6) {
            VStack(alignment: .leading, spacing: 2) {
                Text(item.animeTitle)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.vText)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                Text(subtitleText)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.vLilac)
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            Button(action: onDelete) {
                Image(systemName: "trash")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.vDanger)
                    .frame(width: 30, height: 30)
                    .background(Color.vDanger.opacity(0.12), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Delete download")
        }
    }

    @ViewBuilder
    private var statusContent: some View {
        switch item.state {
        case .downloading, .queued:
            progressBar
            HStack(spacing: 8) {
                Text("\(percentText)  •  \(sizeText)\(item.totalBytes > 0 ? " of \(ByteCountFormatter.string(fromByteCount: item.totalBytes, countStyle: .file))" : "")")
                    .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.vTextTertiary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 0)
                smallButton(title: "Pause", icon: "pause.fill", action: onPause)
            }

        case .paused:
            progressBar
            HStack(spacing: 8) {
                Text("Paused  •  \(percentText)")
                    .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.vGold)
                    .lineLimit(1)
                Spacer(minLength: 0)
                smallButton(title: "Resume", icon: "play.fill", action: onResume)
            }

        case .completed:
            HStack(spacing: 8) {
                HStack(spacing: 5) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(isPlayable ? Color.vSuccess : Color.vDanger)
                    Text(isPlayable ? "Ready offline" : "File missing")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(isPlayable ? Color.vTextSecondary : Color.vDanger)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                if isPlayable {
                    smallButton(title: "Play", icon: "play.fill", action: onPlay, prominent: true)
                }
            }

        case .failed:
            Text(item.errorMessage ?? "Download failed.")
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(Color.vDanger)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                Spacer(minLength: 0)
                smallButton(title: "Retry", icon: "arrow.clockwise", action: onResume)
            }
        }
    }

    private var progressBar: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.1))
                Capsule()
                    .fill(VGradient.accentHorizontal)
                    .frame(width: max(geo.size.width * CGFloat(min(max(item.progress, 0), 1)), 4))
            }
        }
        .frame(height: 5)
    }

    private func smallButton(title: String, icon: String, action: @escaping () -> Void, prominent: Bool = false) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 9, weight: .bold))
                Text(title)
                    .font(.system(size: 11, weight: .bold, design: .rounded))
            }
            .foregroundStyle(prominent ? Color.white : Color.vLavender)
            .padding(.horizontal, 11)
            .padding(.vertical, 7)
            .background {
                if prominent {
                    Capsule().fill(VGradient.accentHorizontal)
                } else {
                    Capsule().fill(Color.vPurple.opacity(0.22))
                }
            }
            .overlay(
                Capsule().strokeBorder(
                    prominent ? Color.white.opacity(0.2) : Color.vStrokeStrong,
                    lineWidth: 1
                )
            )
            .shadow(color: prominent ? Color.vPurple.opacity(0.45) : Color.clear, radius: 8, x: 0, y: 3)
        }
        .buttonStyle(.plain)
    }
}
