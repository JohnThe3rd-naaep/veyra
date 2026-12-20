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

// MARK: - Streaming services

struct StreamingService: Identifiable, Hashable {
    let id: String
    let name: String
    let domains: [String]
    let tagline: String
    let systemImage: String
}

enum LinkInspection: Equatable {
    case streamingService(StreamingService)
    case directMedia(DirectMediaKind, ext: String)
    case webPage
    case invalid
}

// MARK: - Link inspector

enum LinkInspector {
    /// Streaming services that are opened in the in-app browser.
    /// These entries are only used to recognise hostnames and label pasted links.
    static let services: [StreamingService] = [
        StreamingService(
            id: "crunchyroll",
            name: "Crunchyroll",
            domains: ["crunchyroll.com"],
            tagline: "Official anime streaming",
            systemImage: "play.rectangle.fill"
        ),
        StreamingService(
            id: "netflix",
            name: "Netflix",
            domains: ["netflix.com"],
            tagline: "Official anime catalogue",
            systemImage: "tv.fill"
        ),
        StreamingService(
            id: "hidive",
            name: "HIDIVE",
            domains: ["hidive.com"],
            tagline: "Official anime streaming",
            systemImage: "play.rectangle.fill"
        ),
        StreamingService(
            id: "primevideo",
            name: "Prime Video",
            domains: ["primevideo.com", "amazon.com", "amazon.co.uk", "amazon.de", "amazon.co.jp", "amazon.ca", "amazon.com.au"],
            tagline: "Official streaming",
            systemImage: "play.circle.fill"
        ),
        StreamingService(
            id: "disneyplus",
            name: "Disney+",
            domains: ["disneyplus.com"],
            tagline: "Official streaming",
            systemImage: "sparkles"
        ),
        StreamingService(
            id: "hulu",
            name: "Hulu",
            domains: ["hulu.com"],
            tagline: "Official streaming",
            systemImage: "play.rectangle.fill"
        ),
        StreamingService(
            id: "max",
            name: "Max",
            domains: ["max.com", "hbomax.com"],
            tagline: "Official streaming",
            systemImage: "tv.fill"
        ),
        StreamingService(
            id: "tubi",
            name: "Tubi",
            domains: ["tubi.tv", "tubitv.com"],
            tagline: "Free ad-supported streaming",
            systemImage: "play.rectangle.fill"
        ),
        StreamingService(
            id: "plutotv",
            name: "Pluto TV",
            domains: ["pluto.tv"],
            tagline: "Free ad-supported streaming",
            systemImage: "tv.fill"
        ),
        StreamingService(
            id: "retrocrush",
            name: "RetroCrush",
            domains: ["retrocrush.tv"],
            tagline: "Classic anime streaming",
            systemImage: "film.fill"
        ),
        StreamingService(
            id: "youtube",
            name: "YouTube",
            domains: ["youtube.com", "youtu.be", "m.youtube.com", "music.youtube.com"],
            tagline: "Official channels & trailers",
            systemImage: "play.rectangle.fill"
        ),
        StreamingService(
            id: "bilibili",
            name: "Bilibili",
            domains: ["bilibili.tv", "bilibili.com"],
            tagline: "Licensed anime streaming",
            systemImage: "play.rectangle.fill"
        ),
        StreamingService(
            id: "iqiyi",
            name: "iQIYI",
            domains: ["iq.com", "iqiyi.com"],
            tagline: "Licensed anime streaming",
            systemImage: "play.rectangle.fill"
        ),
        StreamingService(
            id: "animeonegai",
            name: "Anime Onegai",
            domains: ["animeonegai.com"],
            tagline: "Licensed anime streaming",
            systemImage: "play.rectangle.fill"
        ),
        StreamingService(
            id: "adn",
            name: "ADN",
            domains: ["animedigitalnetwork.fr"],
            tagline: "Licensed anime streaming (France)",
            systemImage: "play.rectangle.fill"
        )
    ]

    private static let hlsExtensions: Set<String> = ["m3u8"]
    private static let progressiveExtensions: Set<String> = ["mp4", "m4v", "mov"]

    /// Accepts full URLs and bare hosts ("example.com/x.mp4") and returns an http(s) URL.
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

        if let service = service(for: url) {
            return (url, .streamingService(service))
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

    static func service(for url: URL) -> StreamingService? {
        guard let host = url.host?.lowercased() else { return nil }
        return services.first { service in
            service.domains.contains { domain in
                host == domain || host.hasSuffix("." + domain)
            }
        }
    }
}
