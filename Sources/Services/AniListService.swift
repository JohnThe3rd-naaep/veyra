import Foundation

// MARK: - Errors

enum AniListError: LocalizedError {
    case invalidRequest
    case network(String)
    case rateLimited
    case notFound
    case server(String)
    case decoding
    case empty

    var errorDescription: String? {
        switch self {
        case .invalidRequest:
            return "Couldn't prepare the request to AniList."
        case .network(let message):
            return "Network error: \(message)"
        case .rateLimited:
            return "AniList is rate limiting requests right now. Wait a few seconds and try again."
        case .notFound:
            return "AniList couldn't find that title."
        case .server(let message):
            return message
        case .decoding:
            return "AniList sent a response Violet couldn't read. Try again in a moment."
        case .empty:
            return "AniList returned no data. Try again in a moment."
        }
    }
}

// MARK: - Response models

struct MediaPageInfo: Codable, Hashable {
    let currentPage: Int?
    let hasNextPage: Bool?
}

struct MediaPage: Codable {
    let pageInfo: MediaPageInfo?
    let media: [Media]?
}

struct AniListGraphQLError: Codable {
    let message: String?
    let status: Int?
}

struct MediaListResponse: Codable {
    let data: MediaListData?
    let errors: [AniListGraphQLError]?
}

struct MediaListData: Codable {
    let page: MediaPage?

    enum CodingKeys: String, CodingKey {
        case page = "Page"
    }
}

struct MediaDetailResponse: Codable {
    let data: MediaDetailData?
    let errors: [AniListGraphQLError]?
}

struct MediaDetailData: Codable {
    let media: Media?

    enum CodingKeys: String, CodingKey {
        case media = "Media"
    }
}

private struct ErrorEnvelope: Codable {
    let errors: [AniListGraphQLError]?
}

struct MediaSearchResult {
    let items: [Media]
    let hasNextPage: Bool
}

enum SeasonHelper {
    static func current(date: Date = Date()) -> (season: String, year: Int) {
        let calendar = Calendar(identifier: .gregorian)
        let month = calendar.component(.month, from: date)
        let year = calendar.component(.year, from: date)
        let season: String
        switch month {
        case 1...3: season = "WINTER"
        case 4...6: season = "SPRING"
        case 7...9: season = "SUMMER"
        default: season = "FALL"
        }
        return (season, year)
    }

    static func displayName(for season: String) -> String {
        switch season {
        case "WINTER": return "Winter"
        case "SPRING": return "Spring"
        case "SUMMER": return "Summer"
        case "FALL": return "Fall"
        default: return season.capitalized
        }
    }
}

// MARK: - Service

final class AniListService {
    static let shared = AniListService()

    private let endpoint = URL(string: "https://graphql.anilist.co")!
    private let session: URLSession

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 20
        config.timeoutIntervalForResource = 30
        config.requestCachePolicy = .useProtocolCachePolicy
        config.urlCache = URLCache(memoryCapacity: 20 * 1024 * 1024, diskCapacity: 80 * 1024 * 1024)
        session = URLSession(configuration: config)
    }

    // MARK: GraphQL documents

    private static let coreFields = """
    fragment MediaCore on Media {
      id
      title { romaji english native }
      coverImage { extraLarge large medium color }
      bannerImage
      description(asHtml: false)
      episodes
      duration
      status
      season
      seasonYear
      format
      averageScore
      meanScore
      popularity
      genres
      nextAiringEpisode { episode timeUntilAiring airingAt }
      studios(isMain: true) { nodes { name } }
      trailer { id site thumbnail }
    }
    """

    private static let listQuery = """
    query ($page: Int!, $perPage: Int!, $sort: [MediaSort], $season: MediaSeason, $seasonYear: Int, $search: String, $genre: String) {
      Page(page: $page, perPage: $perPage) {
        pageInfo { currentPage hasNextPage }
        media(type: ANIME, isAdult: false, sort: $sort, season: $season, seasonYear: $seasonYear, search: $search, genre: $genre) {
          ...MediaCore
        }
      }
    }
    """

    private static let detailQuery = """
    query ($id: Int!) {
      Media(id: $id, type: ANIME) {
        ...MediaCore
        externalLinks { id url site type }
        streamingEpisodes { title thumbnail url site }
        recommendations(perPage: 12, sort: RATING_DESC) {
          nodes {
            mediaRecommendation { ...MediaCore }
          }
        }
      }
    }
    """

    // MARK: Public API

    func fetchTrending(page: Int = 1, perPage: Int = 20) async throws -> [Media] {
        return try await fetchMedia(variables: [
            "page": page,
            "perPage": perPage,
            "sort": ["TRENDING_DESC"]
        ])
    }

    func fetchSeasonal(page: Int = 1, perPage: Int = 20) async throws -> [Media] {
        let current = SeasonHelper.current()
        return try await fetchMedia(variables: [
            "page": page,
            "perPage": perPage,
            "sort": ["POPULARITY_DESC"],
            "season": current.season,
            "seasonYear": current.year
        ])
    }

    func fetchPopular(page: Int = 1, perPage: Int = 20) async throws -> [Media] {
        return try await fetchMedia(variables: [
            "page": page,
            "perPage": perPage,
            "sort": ["POPULARITY_DESC"]
        ])
    }

    func fetchTopRated(page: Int = 1, perPage: Int = 20) async throws -> [Media] {
        return try await fetchMedia(variables: [
            "page": page,
            "perPage": perPage,
            "sort": ["SCORE_DESC"]
        ])
    }

    func search(query: String?, genre: String?, page: Int = 1, perPage: Int = 24) async throws -> MediaSearchResult {
        var variables: [String: Any] = [
            "page": page,
            "perPage": perPage,
            "sort": ["POPULARITY_DESC"]
        ]
        if let query = query?.trimmingCharacters(in: .whitespacesAndNewlines), !query.isEmpty {
            variables["search"] = query
        }
        if let genre = genre, !genre.isEmpty {
            variables["genre"] = genre
        }

        let data = try await send(query: Self.coreFields + "\n" + Self.listQuery, variables: variables)
        let decoded: MediaListResponse = try decode(MediaListResponse.self, from: data)
        guard let pageObject = decoded.data?.page else {
            if let message = decoded.errors?.first?.message, !message.isEmpty {
                throw AniListError.server(message)
            }
            throw AniListError.empty
        }
        return MediaSearchResult(items: pageObject.media ?? [], hasNextPage: pageObject.pageInfo?.hasNextPage ?? false)
    }

    func fetchDetail(id: Int) async throws -> Media {
        let data = try await send(query: Self.coreFields + "\n" + Self.detailQuery, variables: ["id": id])
        let decoded: MediaDetailResponse = try decode(MediaDetailResponse.self, from: data)
        guard let media = decoded.data?.media else {
            if let message = decoded.errors?.first?.message, !message.isEmpty {
                throw AniListError.server(message)
            }
            throw AniListError.empty
        }
        return media
    }

    // MARK: Private helpers

    private func fetchMedia(variables: [String: Any]) async throws -> [Media] {
        let data = try await send(query: Self.coreFields + "\n" + Self.listQuery, variables: variables)
        let decoded: MediaListResponse = try decode(MediaListResponse.self, from: data)
        guard let page = decoded.data?.page else {
            if let message = decoded.errors?.first?.message, !message.isEmpty {
                throw AniListError.server(message)
            }
            throw AniListError.empty
        }
        return page.media ?? []
    }

    private func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        do {
            // A fresh decoder per call keeps concurrent home-tab requests thread-safe.
            return try JSONDecoder().decode(type, from: data)
        } catch {
            throw AniListError.decoding
        }
    }

    private func send(query: String, variables: [String: Any]) async throws -> Data {
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let payload: [String: Any] = ["query": query, "variables": variables]
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: payload)
        } catch {
            throw AniListError.invalidRequest
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw AniListError.network(error.localizedDescription)
        }

        guard let http = response as? HTTPURLResponse else {
            throw AniListError.network("The server didn't return a valid response.")
        }

        if http.statusCode == 429 {
            throw AniListError.rateLimited
        }

        guard (200..<300).contains(http.statusCode) else {
            if let envelope = try? JSONDecoder().decode(ErrorEnvelope.self, from: data),
               let message = envelope.errors?.first?.message, !message.isEmpty {
                if http.statusCode == 404 {
                    throw AniListError.notFound
                }
                throw AniListError.server(message)
            }
            throw AniListError.server("AniList returned status \(http.statusCode).")
        }

        return data
    }
}
