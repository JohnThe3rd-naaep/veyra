import Foundation

struct DownloadItem: Codable, Hashable, Identifiable {
    enum State: String, Codable {
        case queued
        case downloading
        case paused
        case completed
        case failed

        var title: String {
            switch self {
            case .queued: return "Queued"
            case .downloading: return "Downloading"
            case .paused: return "Paused"
            case .completed: return "Downloaded"
            case .failed: return "Failed"
            }
        }
    }

    let id: UUID
    let mediaId: Int
    let animeTitle: String
    let coverURL: String?
    let episodeNumber: Int
    let episodeTitle: String
    let remoteURL: URL
    let fileName: String
    var state: State
    var progress: Double
    var bytesReceived: Int64
    var totalBytes: Int64
    var createdAt: Date
    var completedAt: Date?
    var errorMessage: String?
}
