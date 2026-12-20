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

    /// Stable catalog key that can't collide between AniList and TMDB ids.
    var uid: String {
        "\(sourceKey):\(kindValue.rawValue):\(id)"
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
        seasonYear ?? tmdbYear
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
        guard let description = description, !description.isEmpty else {
            return "No synopsis available."
        }
        var text = description
        let lineBreaks = ["<br>", "<br/>", "<br />", "<br />\n"]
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
        text = text.replacingOccurrences(of: "\n{3,}", with: "\n\n", options: .regularExpression)
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "No synopsis available." : trimmed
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
        let combined = (externalLinks ?? []) + (tmdbExternalLinks ?? [])
        return combined.filter { $0.url != nil }.sorted { lhs, rhs in
            let l = lhs.type == "STREAMING" ? 0 : 1
            let r = rhs.type == "STREAMING" ? 0 : 1
            return l < r
        }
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
