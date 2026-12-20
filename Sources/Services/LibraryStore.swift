import Foundation
import Combine

final class LibraryStore: ObservableObject {
    /// Keyed by `Media.uid` ("anilist:anime:154587", "tmdb:movie:123", "tmdb:series:1396", …).
    @Published private(set) var entries: [String: LibraryEntry] = [:]
    @Published private(set) var progress: [String: WatchProgress] = [:]

    private let fileURL: URL

    private struct Snapshot: Codable {
        var entries: [LibraryEntry]
        var progress: [WatchProgress]
    }

    init() {
        let fm = FileManager.default
        let base = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first ?? fm.temporaryDirectory
        let directory = base.appendingPathComponent("Veyra", isDirectory: true)
        try? fm.createDirectory(at: directory, withIntermediateDirectories: true)
        fileURL = directory.appendingPathComponent("library.json")
        load()
    }

    // MARK: Queries

    func status(for titleID: String) -> LibraryStatus? {
        entries[titleID]?.status
    }

    func progress(for titleID: String) -> WatchProgress? {
        progress[titleID]
    }

    var sortedEntries: [LibraryEntry] {
        entries.values.sorted { $0.updatedAt > $1.updatedAt }
    }

    func entries(with status: LibraryStatus?) -> [LibraryEntry] {
        sortedEntries.filter { status == nil || $0.status == status }
    }

    var continueWatching: [ContinueItem] {
        progress.values.compactMap { item in
            guard let entry = entries[item.titleID] else { return nil }
            guard entry.status == .watching || entry.status == .paused else { return nil }
            guard !item.isFinished else { return nil }
            return ContinueItem(entry: entry, progress: item)
        }
        .sorted { $0.progress.updatedAt > $1.progress.updatedAt }
    }

    // MARK: Mutations

    func setStatus(_ status: LibraryStatus?, for media: Media) {
        let now = Date()
        let key = media.uid
        if let status = status {
            if var existing = entries[key] {
                existing.status = status
                existing.updatedAt = now
                entries[key] = existing
            } else {
                entries[key] = LibraryEntry(media: media, status: status, addedAt: now, updatedAt: now)
            }
        } else {
            entries.removeValue(forKey: key)
        }
        save()
    }

    func remove(_ titleID: String) {
        entries.removeValue(forKey: titleID)
        progress.removeValue(forKey: titleID)
        save()
    }

    func removeProgress(_ titleID: String) {
        progress.removeValue(forKey: titleID)
        save()
    }

    /// Records playback position. Call with `episode: 0` for movies.
    func updateProgress(media: Media, episode: Int, season: Int? = nil, seconds: Double, duration: Double) {
        if !media.isMovie && episode <= 0 { return }
        let now = Date()
        let key = media.uid
        let incoming = WatchProgress(
            titleID: key,
            episode: episode,
            season: season,
            seconds: max(seconds, 0),
            duration: duration,
            updatedAt: now
        )

        // MARK: Movies

        if media.isMovie {
            progress[key] = incoming
            var entry = entries[key] ?? LibraryEntry(
                media: media,
                status: incoming.isFinished ? .completed : .watching,
                addedAt: now,
                updatedAt: now
            )
            entry.updatedAt = now
            if incoming.isFinished {
                entry.status = .completed
            } else if entry.status == .planning || entry.status == .paused || entry.status == .completed {
                entry.status = .watching
            }
            entries[key] = entry
            save()
            return
        }

        // MARK: Next episode (anime: single sequence; series: season-aware)

        let next: (episode: Int, season: Int?)?
        if media.isSeries {
            let seasons = media.seasonsForPicker
            if let currentSeasonNumber = season ?? seasons.first?.seasonNumber,
               let index = seasons.firstIndex(where: { $0.seasonNumber == currentSeasonNumber }) {
                let current = seasons[index]
                if episode < current.episodeCount {
                    next = (episode: episode + 1, season: current.seasonNumber)
                } else if index + 1 < seasons.count {
                    next = (episode: 1, season: seasons[index + 1].seasonNumber)
                } else {
                    next = nil
                }
            } else {
                next = nil
            }
        } else {
            let totalEpisodes: Int? = {
                if let count = media.episodes, count > 0 { return count }
                if let airing = media.nextAiringEpisode?.episode, airing > 1 { return airing - 1 }
                return nil
            }()
            let hasAnotherEpisode: Bool
            if let total = totalEpisodes {
                hasAnotherEpisode = episode < total
            } else {
                hasAnotherEpisode = media.status != "FINISHED"
            }
            next = hasAnotherEpisode ? (episode: episode + 1, season: season) : nil
        }

        if incoming.isFinished && next == nil {
            // Final episode finished: keep the 100% position and mark the entry completed.
            progress[key] = incoming
            var entry = entries[key] ?? LibraryEntry(media: media, status: .completed, addedAt: now, updatedAt: now)
            entry.status = .completed
            entry.updatedAt = now
            entries[key] = entry
        } else if incoming.isFinished, let next = next {
            // Roll over to the start of the next episode (or next season's first episode).
            progress[key] = WatchProgress(
                titleID: key,
                episode: next.episode,
                season: next.season,
                seconds: 0,
                duration: duration,
                updatedAt: now
            )
            var entry = entries[key] ?? LibraryEntry(media: media, status: .watching, addedAt: now, updatedAt: now)
            entry.updatedAt = now
            if entry.status == .planning || entry.status == .paused {
                entry.status = .watching
            }
            entries[key] = entry
        } else {
            progress[key] = incoming
            var entry = entries[key] ?? LibraryEntry(media: media, status: .watching, addedAt: now, updatedAt: now)
            entry.updatedAt = now
            if entry.status == .planning || entry.status == .paused {
                entry.status = .watching
            }
            entries[key] = entry
        }
        save()
    }

    func resetProgress() {
        progress.removeAll()
        save()
    }

    func clearLibrary() {
        entries.removeAll()
        progress.removeAll()
        save()
    }

    // MARK: Persistence

    private func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        guard let snapshot = try? JSONDecoder().decode(Snapshot.self, from: data) else { return }
        var loadedEntries: [String: LibraryEntry] = [:]
        for entry in snapshot.entries {
            loadedEntries[entry.id] = entry
        }
        var loadedProgress: [String: WatchProgress] = [:]
        for item in snapshot.progress {
            loadedProgress[item.titleID] = item
        }
        entries = loadedEntries
        progress = loadedProgress
    }

    private func save() {
        let snapshot = Snapshot(entries: Array(entries.values), progress: Array(progress.values))
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
