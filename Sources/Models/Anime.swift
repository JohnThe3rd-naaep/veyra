import Foundation

// MARK: - Unified catalog model
//
// `Media` started as the AniList anime model. It now also carries optional
// TMDB fields so anime, movies and TV series can share every screen:
//   - AniList anime: only the original fields are set.
//   - TMDB movie/series: `source == "tmdb"`, `kind == "movie" | "series"`,
//     and the `tmdb*` / `posterURLString` / `backdropURLString` fields are set.

struct Media: Codable, Hashable, Identifiable {
    // AniList fields
    let id: Int
    let title: MediaTitle?
    let coverImage: CoverImage?
    let bannerImage: String?
    let description: String?
    let episodes: Int?
    let duration: Int?
    let status: String?
    let season: String?
    let seasonYear: Int?
    let format: String?
    let averageScore: Int?
    let meanScore: Int?
    let popularity: Int?
    let genres: [String]?
    let nextAiringEpisode: NextAiringEpisode?
    let studios: Studios?
    let trailer: Trailer?
    let externalLinks: [ExternalLink]?
    let streamingEpisodes: [StreamingEpisode]?
    let recommendations: Recommendations?

    // TMDB / unified catalog fields (nil for AniList anime)
    let source: String?
    let kind: String?
    let tmdbTitle: String?
    let tmdbOriginalTitle: String?
    let tmdbOverview: String?
    let tmdbOriginalLanguage: String?
    let posterURLString: String?
    let backdropURLString: String?
    let tmdbYear: Int?
    let tmdbScore: Int?
    let tmdbRuntime: Int?
    let tmdbStatus: String?
    let tmdbFormat: String?
    let tmdbSeasons: [SeasonInfo]?
    let tmdbRecommendations: [Media]?
    let tmdbExternalLinks: [ExternalLink]?

    // Internet Archive / free catalog fields (nil for AniList & TMDB titles)
    let archiveIdentifier: String?
    let archiveTitle: String?
    let archiveOverview: String?
    let archiveYear: Int?
    let archiveCreator: String?
    let archiveLicenseURL: String?
    let archiveFiles: [ArchiveFile]?
}

/// A directly playable / downloadable file listed by the Internet Archive for an item.
struct ArchiveFile: Codable, Hashable, Identifiable {
    let name: String
    let format: String?
    let sizeBytes: Int64?
    let lengthSeconds: Double?
    let height: Int?

    var id: String { name }

    var sizeText: String? {
        guard let size = sizeBytes, size > 0 else { return nil }
        return ByteCountFormatter.string(fromByteCount: size, countStyle: .file)
    }

    var durationText: String? {
        guard let seconds = lengthSeconds, seconds.isFinite, seconds > 0 else { return nil }
        return formatClock(seconds)
    }

    var qualityText: String {
        var parts: [String] = []
        if let height = height, height > 0 {
            parts.append(height >= 720 ? "\(height)p HD" : "\(height)p")
        }
        if let format = format, !format.isEmpty, !format.localizedCaseInsensitiveContains("mpeg4") {
            parts.append(format)
        } else if parts.isEmpty, let format = format, !format.isEmpty {
            parts.append(format)
        }
        if parts.isEmpty {
            parts.append("MP4")
        }
        return parts.joined(separator: " · ")
    }
}

enum TitleKind: String, Codable {
    case anime
    case movie
    case series

    var label: String {
        switch self {
        case .anime: return "Anime"
        case .movie: return "Movie"
        case .series: return "Series"
        }
    }
}

struct SeasonInfo: Codable, Hashable, Identifiable {
    let seasonNumber: Int
    let name: String
    let episodeCount: Int
    let airDate: String?
    let posterURLString: String?

    var id: Int { seasonNumber }
}

struct MediaTitle: Codable, Hashable {
    let romaji: String?
    let english: String?
    let native: String?
}

struct CoverImage: Codable, Hashable {
    let extraLarge: String?
    let large: String?
    let medium: String?
    let color: String?
}

struct NextAiringEpisode: Codable, Hashable {
    let episode: Int?
    let timeUntilAiring: Int?
    let airingAt: Int?
}

struct Studios: Codable, Hashable {
    let nodes: [Studio]?
}

struct Studio: Codable, Hashable {
    let name: String?
}

struct Trailer: Codable, Hashable {
    let id: String?
    let site: String?
    let thumbnail: String?
}

struct ExternalLink: Codable, Hashable {
    let id: Int?
    let url: String?
    let site: String?
    let type: String?
}

struct StreamingEpisode: Codable, Hashable {
    let title: String?
    let thumbnail: String?
    let url: String?
    let site: String?
}

struct Recommendations: Codable, Hashable {
    let nodes: [RecommendationNode]?
}

struct RecommendationNode: Codable, Hashable {
    let mediaRecommendation: Media?
}

// MARK: - Display helpers

extension String {
    var asURL: URL? {
        URL(string: self)
    }
}

extension Media {
    // MARK: Identity & kind

    var sourceKey: String {
        source ?? "anilist"
    }

    var kindValue: TitleKind {
        if let raw = kind, let value = TitleKind(rawValue: raw) {
            return value
        }
        return source == "tmdb" ? .movie : .anime
    }

    var isAnime: Bool { kindValue == .anime }
    var isMovie: Bool { kindValue == .movie }
    var isSeries: Bool { kindValue == .series }

    /// Stable catalog key that can't collide between AniList, TMDB and Internet Archive ids.
    var uid: String {
        if sourceKey == "archive", let archiveIdentifier = archiveIdentifier, !archiveIdentifier.isEmpty {
            return "archive:\(archiveIdentifier)"
        }
        return "\(sourceKey):\(kindValue.rawValue):\(id)"
    }

    /// True for TMDB entries that look like anime (Japanese + Animation) and would duplicate an AniList result.
    var looksLikeAnimeDuplicate: Bool {
        sourceKey == "tmdb"
            && tmdbOriginalLanguage?.lowercased() == "ja"
            && (genres ?? []).contains("Animation")
    }

    // MARK: Titles

    var displayTitle: String {
        if let tmdbTitle = tmdbTitle, !tmdbTitle.isEmpty { return tmdbTitle }
        if let archiveTitle = archiveTitle, !archiveTitle.isEmpty { return archiveTitle }
        if let english = title?.english, !english.isEmpty { return english }
        if let romaji = title?.romaji, !romaji.isEmpty { return romaji }
        if let native = title?.native, !native.isEmpty { return native }
        return "Untitled"
    }

    var secondaryTitle: String? {
        if let tmdbTitle = tmdbTitle, !tmdbTitle.isEmpty,
           let original = tmdbOriginalTitle, !original.isEmpty,
           original != tmdbTitle {
            return original
        }
        guard let english = title?.english, !english.isEmpty,
              let romaji = title?.romaji, !romaji.isEmpty,
              english != romaji else { return nil }
        return romaji
    }

    // MARK: Artwork

    var coverURL: URL? {
        posterURLString?.asURL ?? coverImage?.extraLarge?.asURL ?? coverImage?.large?.asURL ?? coverImage?.medium?.asURL
    }

    var bannerURL: URL? {
        backdropURLString?.asURL ?? bannerImage?.asURL
    }

    // MARK: Stats

    var year: Int? {
        seasonYear ?? tmdbYear ?? archiveYear
    }

    var scoreText: String? {
        if let score = averageScore ?? meanScore ?? tmdbScore {
            return "\(score)%"
        }
        return nil
    }

    var runtimeText: String? {
        guard let minutes = tmdbRuntime, minutes > 0 else { return nil }
        let hours = minutes / 60
        let mins = minutes % 60
        if hours > 0 {
            return mins > 0 ? "\(hours)h \(mins)m" : "\(hours)h"
        }
        return "\(mins)m"
    }

    var episodesText: String {
        if isMovie {
            return runtimeText ?? "Movie"
        }
        if isSeries {
            if let count = episodes, count > 0 {
                return "\(count) ep"
            }
            let seasonTotal = (tmdbSeasons ?? []).reduce(0) { $0 + $1.episodeCount }
            return seasonTotal > 0 ? "\(seasonTotal) ep" : "Series"
        }
        // Anime
        if let count = episodes, count > 0 {
            return "\(count) ep"
        }
        if let next = nextAiringEpisode?.episode {
            return "\(max(next - 1, 0)) ep"
        }
        return "Ongoing"
    }

    var formatText: String {
        if sourceKey == "archive" {
            let license = (archiveLicenseURL ?? "").lowercased()
            if license.contains("publicdomain") {
                return "Public Domain"
            }
            if license.contains("creativecommons") {
                return "Creative Commons"
            }
            return "Free Film"
        }
        if let tmdbFormat = tmdbFormat, !tmdbFormat.isEmpty {
            return tmdbFormat
        }
        guard let format = format else { return "Anime" }
        switch format {
        case "TV": return "TV"
        case "TV_SHORT": return "TV Short"
        case "MOVIE": return "Movie"
        case "SPECIAL": return "Special"
        case "OVA": return "OVA"
        case "ONA": return "ONA"
        case "MUSIC": return "Music"
        default: return format.replacingOccurrences(of: "_", with: " ").capitalized
        }
    }

    var statusText: String {
        if sourceKey == "archive" {
            return "Free to stream"
        }
        if let tmdbStatus = tmdbStatus, !tmdbStatus.isEmpty {
            return tmdbStatus
        }
        if sourceKey == "tmdb" {
            return isMovie ? "Movie" : "Series"
        }
        guard let status = status else { return "Anime" }
        switch status {
        case "FINISHED": return "Finished"
        case "RELEASING": return "Airing"
        case "NOT_YET_RELEASED": return "Upcoming"
        case "CANCELLED": return "Cancelled"
        case "HIATUS": return "Hiatus"
        default: return status.replacingOccurrences(of: "_", with: " ").capitalized
        }
    }

    var seasonText: String? {
        guard let season = season else { return nil }
        let name: String
        switch season {
        case "WINTER": name = "Winter"
        case "SPRING": name = "Spring"
        case "SUMMER": name = "Summer"
        case "FALL": name = "Fall"
        default: name = season.capitalized
        }
        if let year = seasonYear {
            return "\(name) \(year)"
        }
        return name
    }

    var metaLine: String {
        [formatText, episodesText, year.map(String.init)].compactMap { $0 }.joined(separator: "  •  ")
    }

    // MARK: Synopsis

    var cleanDescription: String {
        if let overview = tmdbOverview?.trimmingCharacters(in: .whitespacesAndNewlines), !overview.isEmpty {
            return overview
        }
        if let raw = archiveOverview, !raw.isEmpty {
            let cleaned = Media.plainText(fromHTML: raw)
            if !cleaned.isEmpty { return cleaned }
        }
        guard let description = description, !description.isEmpty else {
            return "No synopsis available."
        }
        let cleaned = Media.plainText(fromHTML: description)
        return cleaned.isEmpty ? "No synopsis available." : cleaned
    }

    /// Strips HTML tags / entities from AniList and Internet Archive descriptions.
    static func plainText(fromHTML raw: String) -> String {
        var text = raw
        let lineBreaks = ["<br>", "<br/>", "<br />", "<br />\n", "<br/>\n", "<p>", "</p>"]
        for token in lineBreaks {
            text = text.replacingOccurrences(of: token, with: "\n")
        }
        text = text.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)

        let entities: [(String, String)] = [
            ("&quot;", "\""),
            ("&#039;", "'"),
            ("&#39;", "'"),
            ("&apos;", "'"),
            ("&lt;", "<"),
            ("&gt;", ">"),
            ("&mdash;", "—"),
            ("&ndash;", "–"),
            ("&nbsp;", " "),
            ("&amp;", "&")
        ]
        for (entity, replacement) in entities {
            text = text.replacingOccurrences(of: entity, with: replacement)
        }

        // Collapse runs of blank lines left behind by stripped tags.
        text = text.replacingOccurrences(of: "[ \t]{2,}", with: " ", options: .regularExpression)
        text = text.replacingOccurrences(of: "\n{3,}", with: "\n\n", options: .regularExpression)
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: Anime-specific extras

    var studioNames: [String] {
        (studios?.nodes ?? []).compactMap { $0.name }.filter { !$0.isEmpty }
    }

    var airingLine: String? {
        guard let next = nextAiringEpisode,
              let episode = next.episode,
              let seconds = next.timeUntilAiring,
              seconds > 0 else { return nil }
        let days = seconds / 86400
        let hours = (seconds % 86400) / 3600
        let minutes = (seconds % 3600) / 60
        if days > 0 { return "Episode \(episode) airs in \(days)d \(hours)h" }
        if hours > 0 { return "Episode \(episode) airs in \(hours)h \(minutes)m" }
        return "Episode \(episode) airs in \(max(minutes, 1))m"
    }

    var trailerURL: URL? {
        guard let trailer = trailer,
              trailer.site?.lowercased() == "youtube",
              let videoID = trailer.id, !videoID.isEmpty else { return nil }
        return URL(string: "https://www.youtube.com/watch?v=\(videoID)")
    }

    // MARK: Links & recommendations

    var sortedExternalLinks: [ExternalLink] {
        var combined = (externalLinks ?? []) + (tmdbExternalLinks ?? [])
        if sourceKey == "archive", let identifier = archiveIdentifier, !identifier.isEmpty {
            combined.append(ExternalLink(id: 9001, url: "https://archive.org/details/\(identifier)", site: "Internet Archive", type: "INFO"))
            if let license = archiveLicenseURL, !license.isEmpty {
                combined.append(ExternalLink(id: 9002, url: license, site: "License", type: "INFO"))
            }
        }
        return combined.filter { $0.url != nil }.sorted { lhs, rhs in
            let l = lhs.type == "STREAMING" ? 0 : 1
            let r = rhs.type == "STREAMING" ? 0 : 1
            return l < r
        }
    }

    // MARK: Internet Archive helpers

    /// TMDB list/search responses only carry partial data; detail screens fetch the rest once.
    var needsArchiveDetail: Bool {
        sourceKey == "archive" && archiveFiles == nil
    }

    var archiveLicenseText: String? {
        guard sourceKey == "archive", let raw = archiveLicenseURL?.lowercased(), !raw.isEmpty else { return nil }
        if raw.contains("publicdomain/zero") {
            return "CC0 · Public Domain"
        }
        if raw.contains("publicdomain") {
            return "Public Domain"
        }
        if raw.contains("creativecommons") {
            return "Creative Commons license"
        }
        return nil
    }

    func archiveFileURL(for file: ArchiveFile) -> URL? {
        guard let identifier = archiveIdentifier, !identifier.isEmpty,
              let encodedID = identifier.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
              let encodedName = file.name.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) else {
            return nil
        }
        return URL(string: "https://archive.org/download/\(encodedID)/\(encodedName)")
    }

    var recommendedMedia: [Media] {
        var seen = Set<String>()
        let combined = (recommendations?.nodes ?? []).compactMap { $0.mediaRecommendation } + (tmdbRecommendations ?? [])
        return combined.filter { seen.insert($0.uid).inserted }
    }

    // MARK: Series helpers

    var seasonsForPicker: [SeasonInfo] {
        (tmdbSeasons ?? []).sorted { $0.seasonNumber < $1.seasonNumber }
    }

    /// TMDB list/search responses only carry partial data; detail screens fetch the rest once.
    var needsTMDBDetail: Bool {
        guard sourceKey == "tmdb" else { return false }
        if tmdbStatus == nil { return true }
        if isSeries && tmdbSeasons == nil { return true }
        if tmdbRecommendations == nil { return true }
        return false
    }
}
