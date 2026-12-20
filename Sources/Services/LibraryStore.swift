import Foundation
import Combine

final class LibraryStore: ObservableObject {
    @Published private(set) var entries: [Int: LibraryEntry] = [:]
    @Published private(set) var progress: [Int: WatchProgress] = [:]

    private let fileURL: URL

    private struct Snapshot: Codable {
        var entries: [LibraryEntry]
        var progress: [WatchProgress]
    }

    init() {
        let fm = FileManager.default
        let base = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first ?? fm.temporaryDirectory
        let directory = base.appendingPathComponent("Violet", isDirectory: true)
        try? fm.createDirectory(at: directory, withIntermediateDirectories: true)
        fileURL = directory.appendingPathComponent("library.json")
        load()
    }

    // MARK: Queries

    func status(for mediaId: Int) -> LibraryStatus? {
        entries[mediaId]?.status
    }

    func progress(for mediaId: Int) -> WatchProgress? {
        progress[mediaId]
    }

    var sortedEntries: [LibraryEntry] {
        entries.values.sorted { $0.updatedAt > $1.updatedAt }
    }

    func entries(with status: LibraryStatus?) -> [LibraryEntry] {
        sortedEntries.filter { status == nil || $0.status == status }
    }

    var continueWatching: [ContinueItem] {
        progress.values.compactMap { item in
            guard let entry = entries[item.mediaId] else { return nil }
            guard entry.status == .watching || entry.status == .paused else { return nil }
            guard !item.isFinished else { return nil }
            return ContinueItem(entry: entry, progress: item)
        }
        .sorted { $0.progress.updatedAt > $1.progress.updatedAt }
    }

    // MARK: Mutations

    func setStatus(_ status: LibraryStatus?, for media: Media) {
        let now = Date()
        if let status = status {
            if var existing = entries[media.id] {
                existing.status = status
                existing.updatedAt = now
                entries[media.id] = existing
            } else {
                entries[media.id] = LibraryEntry(media: media, status: status, addedAt: now, updatedAt: now)
            }
        } else {
            entries.removeValue(forKey: media.id)
        }
        save()
    }

    func remove(_ mediaId: Int) {
        entries.removeValue(forKey: mediaId)
        progress.removeValue(forKey: mediaId)
        save()
    }

    func removeProgress(_ mediaId: Int) {
        progress.removeValue(forKey: mediaId)
        save()
    }

    func updateProgress(media: Media, episode: Int, seconds: Double, duration: Double) {
        guard episode > 0 else { return }
        let now = Date()
        let clamped = max(seconds, 0)
        let incoming = WatchProgress(
            mediaId: media.id,
            episode: episode,
            seconds: clamped,
            duration: duration,
            updatedAt: now
        )

        // Known total from AniList, or inferred from the next airing episode.
        let totalEpisodes: Int? = {
            if let count = media.episodes, count > 0 { return count }
            if let next = media.nextAiringEpisode?.episode, next > 1 { return next - 1 }
            return nil
        }()

        // When the total is unknown, only treat the show as finished if AniList says it has finished airing.
        let hasAnotherEpisode: Bool = {
            if let total = totalEpisodes { return episode < total }
            return media.status != "FINISHED"
        }()

        if incoming.isFinished && !hasAnotherEpisode {
            // Final episode finished: keep the 100% position and mark the entry completed.
            progress[media.id] = incoming
            var entry = entries[media.id] ?? LibraryEntry(media: media, status: .completed, addedAt: now, updatedAt: now)
            entry.status = .completed
            entry.updatedAt = now
            entries[media.id] = entry
        } else if incoming.isFinished {
            // Roll over to the start of the next episode.
            progress[media.id] = WatchProgress(
                mediaId: media.id,
                episode: episode + 1,
                seconds: 0,
                duration: duration,
                updatedAt: now
            )
            var entry = entries[media.id] ?? LibraryEntry(media: media, status: .watching, addedAt: now, updatedAt: now)
            entry.updatedAt = now
            if entry.status == .planning || entry.status == .paused {
                entry.status = .watching
            }
            entries[media.id] = entry
        } else {
            progress[media.id] = incoming
            var entry = entries[media.id] ?? LibraryEntry(media: media, status: .watching, addedAt: now, updatedAt: now)
            entry.updatedAt = now
            if entry.status == .planning || entry.status == .paused {
                entry.status = .watching
            }
            entries[media.id] = entry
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
        var loadedEntries: [Int: LibraryEntry] = [:]
        for entry in snapshot.entries {
            loadedEntries[entry.id] = entry
        }
        var loadedProgress: [Int: WatchProgress] = [:]
        for item in snapshot.progress {
            loadedProgress[item.mediaId] = item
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
