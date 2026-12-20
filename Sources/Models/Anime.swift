import Foundation

// MARK: - AniList media model

struct Media: Codable, Hashable, Identifiable {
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
    let recommendations: Recommendations?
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
    /// Stable library key for AniList anime.
    var uid: String {
        "anilist:anime:\(id)"
    }

    // MARK: Titles

    var displayTitle: String {
        if let english = title?.english, !english.isEmpty { return english }
        if let romaji = title?.romaji, !romaji.isEmpty { return romaji }
        if let native = title?.native, !native.isEmpty { return native }
        return "Untitled"
    }

    var secondaryTitle: String? {
        guard let english = title?.english, !english.isEmpty,
              let romaji = title?.romaji, !romaji.isEmpty,
              english != romaji else { return nil }
        return romaji
    }

    // MARK: Artwork

    var coverURL: URL? {
        coverImage?.extraLarge?.asURL ?? coverImage?.large?.asURL ?? coverImage?.medium?.asURL
    }

    var bannerURL: URL? {
        bannerImage?.asURL
    }

    // MARK: Stats

    var year: Int? {
        seasonYear
    }

    var scoreText: String? {
        if let score = averageScore ?? meanScore {
            return "\(score)%"
        }
        return nil
    }

    var episodesText: String {
        if let count = episodes, count > 0 {
            return "\(count) ep"
        }
        if let next = nextAiringEpisode?.episode {
            return "\(max(next - 1, 0)) ep"
        }
        return "Ongoing"
    }

    var formatText: String {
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
        guard let description = description, !description.isEmpty else {
            return "No synopsis available."
        }
        let cleaned = Media.plainText(fromHTML: description)
        return cleaned.isEmpty ? "No synopsis available." : cleaned
    }

    /// Strips HTML tags / entities from AniList descriptions.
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

    // MARK: Anime extras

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

    // MARK: Recommendations

    var recommendedMedia: [Media] {
        var seen = Set<String>()
        let combined = (recommendations?.nodes ?? []).compactMap { $0.mediaRecommendation }
        return combined.filter { seen.insert($0.uid).inserted }
    }
}
