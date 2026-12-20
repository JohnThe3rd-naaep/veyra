import Foundation

// MARK: - Errors

enum TMDBError: LocalizedError {
    case missingKey
    case invalidKey
    case notFound
    case rateLimited
    case network(String)
    case server(String)
    case decoding
    case invalidURL

    var errorDescription: String? {
        switch self {
        case .missingKey:
            return "Add your free TMDB API key in Settings → Movies & Series to browse movies and TV series."
        case .invalidKey:
            return "TMDB rejected the API key. Double-check it in Settings → Movies & Series."
        case .notFound:
            return "TMDB couldn't find that title."
        case .rateLimited:
            return "TMDB is rate limiting requests right now. Try again shortly."
        case .network(let message):
            return "Network error: \(message)"
        case .server(let message):
            return message
        case .decoding:
            return "TMDB sent a response Veyra couldn't read. Try again in a moment."
        case .invalidURL:
            return "Couldn't build the request to TMDB."
        }
    }
}

// MARK: - DTOs

struct TMDBPage {
    let items: [Media]
    let hasNext: Bool
}

private struct TMDBGenre: Decodable {
    let id: Int?
    let name: String?
}

private struct TMDBSeasonDTO: Decodable {
    let seasonNumber: Int?
    let name: String?
    let episodeCount: Int?
    let airDate: String?
    let posterPath: String?

    enum CodingKeys: String, CodingKey {
        case seasonNumber = "season_number"
        case name
        case episodeCount = "episode_count"
        case airDate = "air_date"
        case posterPath = "poster_path"
    }
}

private struct TMDBRecommendationsDTO: Decodable {
    let results: [TMDBItem]?
}

private struct TMDBItem: Decodable {
    let id: Int
    let mediaType: String?
    let title: String?
    let name: String?
    let originalTitle: String?
    let originalName: String?
    let overview: String?
    let posterPath: String?
    let backdropPath: String?
    let voteAverage: Double?
    let releaseDate: String?
    let firstAirDate: String?
    let genreIDS: [Int]?
    let originalLanguage: String?
    // Detail-only fields (nil in list/search responses)
    let genres: [TMDBGenre]?
    let runtime: Int?
    let status: String?
    let homepage: String?
    let numberOfEpisodes: Int?
    let seasons: [TMDBSeasonDTO]?
    let recommendations: TMDBRecommendationsDTO?

    enum CodingKeys: String, CodingKey {
        case id
        case mediaType = "media_type"
        case title
        case name
        case originalTitle = "original_title"
        case originalName = "original_name"
        case overview
        case posterPath = "poster_path"
        case backdropPath = "backdrop_path"
        case voteAverage = "vote_average"
        case releaseDate = "release_date"
        case firstAirDate = "first_air_date"
        case genreIDS = "genre_ids"
        case originalLanguage = "original_language"
        case genres
        case runtime
        case status
        case homepage
        case numberOfEpisodes = "number_of_episodes"
        case seasons
        case recommendations
    }
}

private struct TMDBListResponse: Decodable {
    let page: Int?
    let results: [TMDBItem]?
    let totalPages: Int?

    enum CodingKeys: String, CodingKey {
        case page
        case results
        case totalPages = "total_pages"
    }
}

private struct TMDBErrorEnvelope: Decodable {
    let statusMessage: String?

    enum CodingKeys: String, CodingKey {
        case statusMessage = "status_message"
    }
}

// MARK: - Mapping into Media

extension Media {
    /// Memberwise factory for TMDB movies & series (keeps all AniList fields nil).
    static func makeTMDB(
        id: Int,
        kind: TitleKind,
        title: String,
        originalTitle: String?,
        overview: String?,
        originalLanguage: String?,
        posterPath: String?,
        backdropPath: String?,
        year: Int?,
        score: Int?,
        runtime: Int?,
        episodeCount: Int?,
        status: String?,
        format: String,
        genres: [String],
        seasons: [SeasonInfo]?,
        recommendations: [Media]?,
        externalLinks: [ExternalLink]?
    ) -> Media {
        Media(
            id: id,
            title: nil,
            coverImage: nil,
            bannerImage: nil,
            description: nil,
            episodes: episodeCount,
            duration: runtime,
            status: nil,
            season: nil,
            seasonYear: nil,
            format: nil,
            averageScore: nil,
            meanScore: nil,
            popularity: nil,
            genres: genres.isEmpty ? nil : genres,
            nextAiringEpisode: nil,
            studios: nil,
            trailer: nil,
            externalLinks: nil,
            streamingEpisodes: nil,
            recommendations: nil,
            source: "tmdb",
            kind: kind.rawValue,
            tmdbTitle: title,
            tmdbOriginalTitle: originalTitle,
            tmdbOverview: overview,
            tmdbOriginalLanguage: originalLanguage,
            posterURLString: posterPath.map { TMDBService.imageBase + "/w500" + $0 },
            backdropURLString: backdropPath.map { TMDBService.imageBase + "/w1280" + $0 },
            tmdbYear: year,
            tmdbScore: score,
            tmdbRuntime: runtime,
            tmdbStatus: status,
            tmdbFormat: format,
            tmdbSeasons: seasons,
            tmdbRecommendations: recommendations,
            tmdbExternalLinks: externalLinks,
            archiveIdentifier: nil,
            archiveTitle: nil,
            archiveOverview: nil,
            archiveYear: nil,
            archiveCreator: nil,
            archiveLicenseURL: nil,
            archiveFiles: nil
        )
    }
}

// MARK: - Service

final class TMDBService {
    static let shared = TMDBService()
    static let imageBase = "https://image.tmdb.org/t/p"

    private let apiBase = "https://api.themoviedb.org/3"
    private let session: URLSession

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 20
        config.timeoutIntervalForResource = 30
        config.requestCachePolicy = .useProtocolCachePolicy
        config.urlCache = URLCache(memoryCapacity: 20 * 1024 * 1024, diskCapacity: 80 * 1024 * 1024)
        session = URLSession(configuration: config)
    }

    // MARK: Public API

    func fetchPopularMovies(apiKey: String, page: Int = 1) async throws -> TMDBPage {
        return try await fetchList(path: "/movie/popular", query: [pageItem(page)], apiKey: apiKey, defaultKind: .movie)
    }

    func fetchTopRatedMovies(apiKey: String, page: Int = 1) async throws -> TMDBPage {
        return try await fetchList(path: "/movie/top_rated", query: [pageItem(page)], apiKey: apiKey, defaultKind: .movie)
    }

    func fetchPopularSeries(apiKey: String, page: Int = 1) async throws -> TMDBPage {
        return try await fetchList(path: "/tv/popular", query: [pageItem(page)], apiKey: apiKey, defaultKind: .series)
    }

    func fetchTopRatedSeries(apiKey: String, page: Int = 1) async throws -> TMDBPage {
        return try await fetchList(path: "/tv/top_rated", query: [pageItem(page)], apiKey: apiKey, defaultKind: .series)
    }

    /// Mixed movies + TV (TMDB trending). Persons are skipped.
    func fetchTrending(apiKey: String, page: Int = 1) async throws -> TMDBPage {
        return try await fetchList(path: "/trending/all/week", query: [pageItem(page)], apiKey: apiKey, defaultKind: nil)
    }

    func searchMovies(apiKey: String, query: String, page: Int = 1) async throws -> TMDBPage {
        let items = [
            pageItem(page),
            URLQueryItem(name: "query", value: query),
            URLQueryItem(name: "include_adult", value: "false")
        ]
        return try await fetchList(path: "/search/movie", query: items, apiKey: apiKey, defaultKind: .movie)
    }

    func searchSeries(apiKey: String, query: String, page: Int = 1) async throws -> TMDBPage {
        let items = [
            pageItem(page),
            URLQueryItem(name: "query", value: query),
            URLQueryItem(name: "include_adult", value: "false")
        ]
        return try await fetchList(path: "/search/tv", query: items, apiKey: apiKey, defaultKind: .series)
    }

    /// Mixed movie + TV search. Persons are skipped.
    func searchMulti(apiKey: String, query: String, page: Int = 1) async throws -> TMDBPage {
        let items = [
            pageItem(page),
            URLQueryItem(name: "query", value: query),
            URLQueryItem(name: "include_adult", value: "false")
        ]
        return try await fetchList(path: "/search/multi", query: items, apiKey: apiKey, defaultKind: nil)
    }

    func fetchDetail(id: Int, kind: TitleKind, apiKey: String) async throws -> Media {
        let path = kind == .movie ? "/movie/\(id)" : "/tv/\(id)"
        let data = try await send(path: path, query: [URLQueryItem(name: "append_to_response", value: "recommendations")], apiKey: apiKey)
        let raw: TMDBItem = try decode(TMDBItem.self, from: data)
        return TMDBService.makeMedia(from: raw, kind: kind)
    }

    // MARK: Listing

    private func pageItem(_ page: Int) -> URLQueryItem {
        URLQueryItem(name: "page", value: "\(page)")
    }

    private func fetchList(path: String, query: [URLQueryItem], apiKey: String, defaultKind: TitleKind?) async throws -> TMDBPage {
        let data = try await send(path: path, query: query, apiKey: apiKey)
        let decoded: TMDBListResponse = try decode(TMDBListResponse.self, from: data)

        var mapped: [Media] = []
        var seen = Set<String>()
        for raw in decoded.results ?? [] {
            guard let item = TMDBService.mapItem(raw, defaultKind: defaultKind) else { continue }
            if seen.insert(item.uid).inserted {
                mapped.append(item)
            }
        }

        let current = decoded.page ?? 1
        let total = decoded.totalPages ?? current
        let hasNext = current < total && current < 500
        return TMDBPage(items: mapped, hasNext: hasNext)
    }

    // MARK: Mapping

    private static let genreNames: [Int: String] = [
        28: "Action", 12: "Adventure", 16: "Animation", 35: "Comedy", 80: "Crime", 99: "Documentary",
        18: "Drama", 10751: "Family", 14: "Fantasy", 36: "History", 27: "Horror", 10402: "Music",
        9648: "Mystery", 10749: "Romance", 878: "Sci-Fi", 10770: "TV Movie", 53: "Thriller",
        10752: "War", 37: "Western", 10759: "Action & Adventure", 10762: "Kids", 10763: "News",
        10764: "Reality", 10765: "Sci-Fi & Fantasy", 10766: "Soap", 10767: "Talk", 10768: "War & Politics"
    ]

    private static func mapItem(_ raw: TMDBItem, defaultKind: TitleKind?) -> Media? {
        let resolvedKind: TitleKind
        if let type = raw.mediaType, !type.isEmpty {
            if type == "movie" {
                resolvedKind = .movie
            } else if type == "tv" {
                resolvedKind = .series
            } else {
                return nil // e.g. "person" in multi/trending responses
            }
        } else if let fallback = defaultKind {
            resolvedKind = fallback
        } else {
            return nil
        }
        return makeMedia(from: raw, kind: resolvedKind)
    }

    private static func displayStatus(_ raw: String?) -> String? {
        guard let raw = raw, !raw.isEmpty else { return nil }
        switch raw {
        case "Returning Series": return "Returning"
        case "Ended": return "Ended"
        case "Canceled", "Cancelled": return "Cancelled"
        case "In Production": return "In Production"
        case "Post Production": return "Post Production"
        case "Planned": return "Planned"
        case "Rumored": return "Rumored"
        case "Released": return "Released"
        default: return raw
        }
    }

    private static func makeMedia(from raw: TMDBItem, kind: TitleKind) -> Media {
        let isMovie = kind == .movie
        let title = (isMovie ? raw.title : raw.name) ?? raw.originalTitle ?? raw.originalName ?? "Untitled"
        let original = isMovie ? raw.originalTitle : raw.originalName
        let dateString = isMovie ? raw.releaseDate : raw.firstAirDate
        let year = dateString.flatMap { Int($0.prefix(4)) }

        let score: Int? = {
            guard let vote = raw.voteAverage, vote > 0 else { return nil }
            return min(max(Int((vote * 10).rounded()), 0), 100)
        }()

        let genres: [String] = {
            if let detailed = raw.genres, !detailed.isEmpty {
                return detailed.compactMap { $0.name }.filter { !$0.isEmpty }
            }
            var seen = Set<String>()
            return (raw.genreIDS ?? []).compactMap { TMDBService.genreNames[$0] }.filter { seen.insert($0).inserted }
        }()

        let seasons: [SeasonInfo]? = {
            guard kind == .series, let rawSeasons = raw.seasons else { return nil }
            let mapped: [SeasonInfo] = rawSeasons.compactMap { season -> SeasonInfo? in
                let number = season.seasonNumber ?? 0
                let count = season.episodeCount ?? 0
                guard number >= 1, count > 0 else { return nil }
                let name: String
                if let rawName = season.name, !rawName.isEmpty {
                    name = rawName
                } else {
                    name = "Season \(number)"
                }
                return SeasonInfo(
                    seasonNumber: number,
                    name: name,
                    episodeCount: count,
                    airDate: season.airDate,
                    posterURLString: season.posterPath.map { TMDBService.imageBase + "/w500" + $0 }
                )
            }.sorted { $0.seasonNumber < $1.seasonNumber }
            return mapped.isEmpty ? nil : mapped
        }()

        let status = displayStatus(raw.status)
        let format = isMovie ? "Movie" : "Series"

        var links: [ExternalLink] = []
        if let homepage = raw.homepage?.trimmingCharacters(in: .whitespacesAndNewlines), !homepage.isEmpty,
           let url = URL(string: homepage),
           let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https",
           let host = url.host, !host.isEmpty {
            links.append(ExternalLink(id: 1, url: homepage, site: "Official Site", type: "INFO"))
        }
        let tmdbPage = "https://www.themoviedb.org/\(isMovie ? "movie" : "tv")/\(raw.id)"
        links.append(ExternalLink(id: 2, url: tmdbPage, site: "TMDB", type: "INFO"))

        let recommendations: [Media]? = {
            guard let results = raw.recommendations?.results, !results.isEmpty else { return nil }
            var seen = Set<String>()
            var output: [Media] = []
            for item in results {
                guard output.count < 12 else { break }
                let recKind: TitleKind
                if let type = item.mediaType, !type.isEmpty {
                    if type == "movie" {
                        recKind = .movie
                    } else if type == "tv" {
                        recKind = .series
                    } else {
                        continue
                    }
                } else {
                    recKind = kind
                }
                let mapped = TMDBService.makeMedia(from: item, kind: recKind)
                if seen.insert(mapped.uid).inserted {
                    output.append(mapped)
                }
            }
            return output.isEmpty ? nil : output
        }()

        let episodeCount: Int? = kind == .series ? raw.numberOfEpisodes : nil
        let runtime: Int? = isMovie ? raw.runtime : nil

        return Media.makeTMDB(
            id: raw.id,
            kind: kind,
            title: title,
            originalTitle: original,
            overview: raw.overview,
            originalLanguage: raw.originalLanguage,
            posterPath: raw.posterPath,
            backdropPath: raw.backdropPath,
            year: year,
            score: score,
            runtime: runtime,
            episodeCount: episodeCount,
            status: status,
            format: format,
            genres: genres,
            seasons: seasons,
            recommendations: recommendations,
            externalLinks: links
        )
    }

    // MARK: Networking

    private func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        do {
            return try JSONDecoder().decode(type, from: data)
        } catch {
            throw TMDBError.decoding
        }
    }

    private func send(path: String, query: [URLQueryItem], apiKey: String) async throws -> Data {
        let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { throw TMDBError.missingKey }

        // v4 Read Access Tokens are JWTs (start with "eyJ") and use a Bearer header.
        // v3 API keys go in the api_key query parameter.
        let isBearer = key.hasPrefix("eyJ")

        var items = query
        items.append(URLQueryItem(name: "language", value: "en-US"))
        if !isBearer {
            items.append(URLQueryItem(name: "api_key", value: key))
        }

        guard var components = URLComponents(string: apiBase + path) else {
            throw TMDBError.invalidURL
        }
        components.queryItems = items
        guard let url = components.url else {
            throw TMDBError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if isBearer {
            request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw TMDBError.network(error.localizedDescription)
        }

        guard let http = response as? HTTPURLResponse else {
            throw TMDBError.network("The server didn't return a valid response.")
        }

        switch http.statusCode {
        case 200..<300:
            return data
        case 401:
            throw TMDBError.invalidKey
        case 404:
            throw TMDBError.notFound
        case 429:
            throw TMDBError.rateLimited
        default:
            if let envelope = try? JSONDecoder().decode(TMDBErrorEnvelope.self, from: data),
               let message = envelope.statusMessage, !message.isEmpty {
                throw TMDBError.server(message)
            }
            throw TMDBError.server("TMDB returned status \(http.statusCode).")
        }
    }
}
