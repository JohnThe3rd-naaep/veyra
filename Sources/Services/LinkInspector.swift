import Foundation

// MARK: - Direct media

enum DirectMediaKind: String {
    case hls
    case progressive

    var title: String {
        switch self {
        case .hls: return "HLS stream"
        case .progressive: return "Progressive video"
        }
    }

    var canDownload: Bool {
        self == .progressive
    }
}

enum LinkInspection: Equatable {
    case directMedia(DirectMediaKind, ext: String)
    case webPage
    case invalid
}

// MARK: - Link inspector

/// Classifies a pasted URL: either a direct video file (played/downloaded as-is) or a regular web page.
enum LinkInspector {
    private static let hlsExtensions: Set<String> = ["m3u8"]
    private static let progressiveExtensions: Set<String> = ["mp4", "m4v", "mov"]

    /// Accepts full URLs and bare hosts ("example.com/video.mp4") and returns an http(s) URL.
    static func normalize(_ raw: String) -> URL? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !trimmed.contains(" ") else { return nil }

        if let url = URL(string: trimmed),
           let scheme = url.scheme?.lowercased(),
           scheme == "http" || scheme == "https",
           let host = url.host, !host.isEmpty {
            return url
        }

        if !trimmed.contains("://"),
           let url = URL(string: "https://" + trimmed),
           let host = url.host, !host.isEmpty {
            return url
        }

        return nil
    }

    static func inspect(_ raw: String) -> (url: URL?, inspection: LinkInspection) {
        guard let url = normalize(raw) else {
            return (nil, .invalid)
        }

        let ext = url.pathExtension.lowercased()
        if hlsExtensions.contains(ext) {
            return (url, .directMedia(.hls, ext: ext))
        }
        if progressiveExtensions.contains(ext) {
            return (url, .directMedia(.progressive, ext: ext))
        }

        return (url, .webPage)
    }
}
