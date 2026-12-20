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
    var episode: Int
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

    /// Short label such as "Episode 3".
    func shortLabel(for media: Media) -> String {
        "Episode \(episode)"
    }

    /// Uppercase badge label for cards such as Continue Watching.
    func badgeText(for media: Media) -> String {
        "EPISODE \(episode)"
    }
}

struct ContinueItem: Identifiable {
    let entry: LibraryEntry
    let progress: WatchProgress

    var id: String { entry.id }
}
