import SwiftUI

struct LibraryView: View {
    @EnvironmentObject private var library: LibraryStore
    @EnvironmentObject private var appState: AppState
    @State private var filter: LibraryStatus? = nil

    var body: some View {
        NavigationStack {
            ZStack {
                VeyraBackground()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        ScreenHeader(title: "My Library", subtitle: subtitle)

                        VStack(alignment: .leading, spacing: 16) {
                            filterRow
                            content
                        }
                        .padding(.horizontal, 18)
                    }
                    .padding(.bottom, 28)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Media.self) { media in
                AnimeDetailView(media: media)
            }
        }
    }

    private var subtitle: String {
        if library.entries.isEmpty {
            return "Your watchlist lives here"
        }
        let titles = library.entries.count
        let inProgress = library.continueWatching.count
        return "\(titles) title\(titles == 1 ? "" : "s")  •  \(inProgress) in progress"
    }

    private var filterRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Button {
                    filter = nil
                } label: {
                    Chip(title: "All \(library.entries.count)", isSelected: filter == nil, icon: "square.grid.2x2.fill")
                }
                .buttonStyle(.plain)

                ForEach(LibraryStatus.allCases) { status in
                    let count = library.entries.values.filter { $0.status == status }.count
                    Button {
                        filter = status
                    } label: {
                        Chip(
                            title: count > 0 ? "\(status.title) \(count)" : status.title,
                            isSelected: filter == status,
                            icon: status.systemImage
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 2)
        }
    }

    @ViewBuilder
    private var content: some View {
        let entries = filteredEntries

        if library.entries.isEmpty {
            EmptyStateView(
                icon: "rectangle.stack.fill",
                title: "Your library is empty",
                message: "Add anime, movies or series to your library from any details page to track what you're watching, plan to watch, and have finished.",
                actionTitle: "Explore Titles",
                action: { appState.openAnimeSearch() }
            )
        } else if entries.isEmpty {
            EmptyStateView(
                icon: "tray",
                title: "Nothing here yet",
                message: "Titles marked as \(filter?.title ?? "this") will show up here."
            )
        } else {
            LazyVStack(spacing: 12) {
                ForEach(entries) { entry in
                    LibraryRow(entry: entry, progress: library.progress(for: entry.id))
                }
            }
        }
    }

    private var filteredEntries: [LibraryEntry] {
        library.entries(with: filter)
    }
}

// MARK: - Row

private struct LibraryRow: View {
    let entry: LibraryEntry
    let progress: WatchProgress?

    @EnvironmentObject private var library: LibraryStore

    var body: some View {
        NavigationLink(value: entry.media) {
            HStack(alignment: .top, spacing: 12) {
                PosterArt(url: entry.media.coverURL, cornerRadius: 12)
                    .frame(width: 74, height: 111)

                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .top, spacing: 6) {
                        Text(entry.media.displayTitle)
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.vText)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                        Spacer(minLength: 4)
                        StatusBadge(status: entry.status)
                    }

                    Text(entry.media.metaLine)
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.vTextSecondary)
                        .lineLimit(1)

                    if let progress = progress {
                        VStack(alignment: .leading, spacing: 4) {
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(Color.white.opacity(0.1))
                                    Capsule()
                                        .fill(VGradient.accentHorizontal)
                                        .frame(width: max(geo.size.width * CGFloat(progress.fraction), 4))
                                }
                            }
                            .frame(height: 4)

                            Text(progressText(progress))
                                .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                                .foregroundStyle(Color.vTextTertiary)
                                .lineLimit(1)
                        }
                    } else if let score = entry.media.scoreText {
                        HStack(spacing: 4) {
                            Image(systemName: "star.fill")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(Color.vGold)
                            Text("\(score) on AniList")
                                .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                                .foregroundStyle(Color.vTextTertiary)
                        }
                    }

                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(12)
            .background(VGradient.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(Color.vStroke, lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
        .contextMenu {
            ForEach(LibraryStatus.allCases) { status in
                Button {
                    library.setStatus(status, for: entry.media)
                } label: {
                    Label(status.title, systemImage: status.systemImage)
                }
            }
            Divider()
            Button(role: .destructive) {
                library.remove(entry.id)
            } label: {
                Label("Remove from Library", systemImage: "trash")
            }
        }
    }

    private func progressText(_ progress: WatchProgress) -> String {
        let label = progress.shortLabel(for: entry.media)
        if progress.isFinished {
            return entry.media.isMovie ? "Movie finished" : "\(label) finished"
        }
        if progress.seconds < 1 {
            return "\(label)  •  Not started"
        }
        if progress.duration > 0 {
            return "\(label)  •  \(formatClock(progress.seconds)) / \(formatClock(progress.duration))"
        }
        return label
    }
}
