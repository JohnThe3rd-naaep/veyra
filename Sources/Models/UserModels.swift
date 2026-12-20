import Foundation

// MARK: - Library

enum LibraryStatus: String, Codable, CaseIterable, Identifiable {
    case watching
    case planning
    case completed
    case paused
    case dropped

    var id: String { rawValue }

    var title: String {
        switch self {
        case .watching: return "Watching"
        case .planning: return "Planned"
        case .completed: return "Completed"
        case .paused: return "Paused"
        case .dropped: return "Dropped"
        }
    }

    var systemImage: String {
        switch self {
        case .watching: return "play.fill"
        case .planning: return "bookmark.fill"
        case .completed: return "checkmark.circle.fill"
        case .paused: return "pause.fill"
        case .dropped: return "xmark.circle.fill"
        }
    }
}

struct LibraryEntry: Codable, Hashable, Identifiable {
    let media: Media
    var status: LibraryStatus
    var addedAt: Date
    var updatedAt: Date

    var id: String { media.uid }
}

struct WatchProgress: Codable, Hashable {
    var titleID: String
    /// Episode number; 0 for movies.
    var episode: Int
    /// Season number for TV series; nil for anime and movies.
    var season: Int?
    var seconds: Double
    var duration: Double
    var updatedAt: Date

    var fraction: Double {
        guard duration > 0 else { return 0 }
        return min(max(seconds / duration, 0), 1)
    }

    var isFinished: Bool {
        duration > 0 && fraction >= 0.95
    }

    /// Short label such as "S1 E3", "Episode 3" or "Movie".
    func shortLabel(for media: Media) -> String {
        if media.isMovie { return "Movie" }
        if let season = season, season > 0 {
            return "S\(season) E\(episode)"
        }
        return "Episode \(episode)"
    }

    /// Uppercase badge label for cards such as Continue Watching.
    func badgeText(for media: Media) -> String {
        if media.isMovie { return "MOVIE" }
        if let season = season, season > 0 {
            return "S\(season)  •  EPISODE \(episode)"
        }
        return "EPISODE \(episode)"
    }
}

struct ContinueItem: Identifiable {
    let entry: LibraryEntry
    let progress: WatchProgress

    var id: String { entry.id }
}
