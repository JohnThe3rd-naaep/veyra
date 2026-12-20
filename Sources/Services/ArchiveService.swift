import Foundation

// MARK: - Errors & page type

enum ArchiveError: LocalizedError {
    case network(String)
    case server(String)
    case notFound
    case decoding

    var errorDescription: String? {
        switch self {
        case .network(let message):
            return "Network error: \(message)"
        case .server(let message):
            return message
        case .notFound:
            return "The Internet Archive couldn't find that item."
        case .decoding:
            return "The Internet Archive sent a response Veyra couldn't read."
        }
    }
}

struct ArchivePage {
    let items: [Media]
    let hasNext: Bool
}

// MARK: - Factory

extension Media {
    /// Builds a free-catalog movie backed by an Internet Archive item.
    static func makeArchive(
        identifier: String,
        title: String,
        overview: String?,
        year: Int?,
        creator: String?,
        licenseURL: String?,
        genres: [String],
        files: [ArchiveFile]?
    ) -> Media {
        let encodedID = identifier.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? identifier
        return Media(
            id: ArchiveService.stableID(for: identifier),
            title: nil,
            coverImage: nil,
            bannerImage: nil,
            description: nil,
            episodes: nil,
            duration: nil,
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
            source: "archive",
            kind: TitleKind.movie.rawValue,
            tmdbTitle: nil,
            tmdbOriginalTitle: nil,
            tmdbOverview: nil,
            tmdbOriginalLanguage: nil,
            posterURLString: "https://archive.org/services/img/" + encodedID,
            backdropURLString: nil,
            tmdbYear: nil,
            tmdbScore: nil,
            tmdbRuntime: nil,
            tmdbStatus: nil,
            tmdbFormat: nil,
            tmdbSeasons: nil,
            tmdbRecommendations: nil,
            tmdbExternalLinks: nil,
            archiveIdentifier: identifier,
            archiveTitle: title,
            archiveOverview: overview,
            archiveYear: year,
            archiveCreator: creator,
            archiveLicenseURL: licenseURL,
            archiveFiles: files
        )
    }
}

// MARK: - Service

/// Legal free catalog: public-domain and Creative Commons films from the Internet Archive.
/// - Search: advancedsearch.php (no API key)
/// - Detail: metadata/{identifier} (metadata + direct MP4 / M4V / MOV files)
final class ArchiveService {
    static let shared = ArchiveService()

    private let session: URLSession

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 25
        config.timeoutIntervalForResource = 40
        config.requestCachePolicy = .useProtocolCachePolicy
        config.urlCache = URLCache(memoryCapacity: 20 * 1024 * 1024, diskCapacity: 80 * 1024 * 1024)
        session = URLSession(configuration: config)
    }

    // MARK: Queries

    /// Public-domain / Creative Commons feature films, most downloaded first.
    private static let licenseFilter = "(licenseurl:*publicdomain* OR licenseurl:*creativecommons*)"
    private static let freeFilmsQuery = "collection:feature_films AND mediatype:movies AND " + licenseFilter

    /// Deterministic non-negative id derived from the Archive identifier (FNV-1a).
    static func stableID(for identifier: String) -> Int {
        var hash: UInt32 = 2166136261
        for byte in identifier.utf8 {
            hash ^= UInt32(byte)
            hash = hash &* 16777619
        }
        return Int(hash & 0x7FFFFFFF)
    }

    func fetchFreeFilms(page: Int = 1, rows: Int = 20) async throws -> ArchivePage {
        return try await search(query: Self.freeFilmsQuery, page: page, rows: rows)
    }

    func searchFreeFilms(query: String, page: Int = 1, rows: Int = 24) async throws -> ArchivePage {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return try await fetchFreeFilms(page: page, rows: rows)
        }
        let safeQuery = Self.sanitizedQuery(trimmed)
        guard !safeQuery.isEmpty else {
            return try await fetchFreeFilms(page: page, rows: rows)
        }
        let fullQuery = "mediatype:movies AND " + Self.licenseFilter + " AND (\(safeQuery))"
        return try await search(query: fullQuery, page: page, rows: rows)
    }

    // MARK: Search

    private func search(query: String, page: Int, rows: Int) async throws -> ArchivePage {
        var components = URLComponents(string: "https://archive.org/advancedsearch.php")
        var items: [URLQueryItem] = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "rows", value: "\(rows)"),
            URLQueryItem(name: "page", value: "\(max(page, 1))"),
            URLQueryItem(name: "output", value: "json"),
            URLQueryItem(name: "sort[]", value: "downloads desc")
        ]
        for field in ["identifier", "title", "description", "year", "creator", "licenseurl", "subject"] {
            items.append(URLQueryItem(name: "fl[]", value: field))
        }
        components?.queryItems = items
        guard let url = components?.url else {
            throw ArchiveError.network("Couldn't build the Internet Archive search request.")
        }

        let data = try await get(url)
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let response = json["response"] as? [String: Any],
              let docs = response["docs"] as? [[String: Any]] else {
            throw ArchiveError.decoding
        }

        let numFound = (response["numFound"] as? NSNumber)?.intValue ?? 0
        let start = (response["start"] as? NSNumber)?.intValue ?? 0

        var results: [Media] = []
        var seen = Set<String>()
        for doc in docs {
            guard let identifier = Self.firstString(doc["identifier"])?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !identifier.isEmpty,
                  let title = Self.firstString(doc["title"])?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !title.isEmpty else { continue }
            guard seen.insert(identifier).inserted else { continue }

            let overview = Self.descriptionString(doc["description"])
            let year = Self.parseYear(Self.firstString(doc["year"]))
            let creator = Self.firstString(doc["creator"])?.trimmingCharacters(in: .whitespacesAndNewlines)
            let license = Self.firstString(doc["licenseurl"])?.trimmingCharacters(in: .whitespacesAndNewlines)
            let genres = Self.parseSubjects(doc["subject"])

            results.append(
                Media.makeArchive(
                    identifier: identifier,
                    title: title,
                    overview: overview,
                    year: year,
                    creator: (creator?.isEmpty == false) ? creator : nil,
                    licenseURL: (license?.isEmpty == false) ? license : nil,
                    genres: genres,
                    files: nil
                )
            )
        }

        let hasNext = !docs.isEmpty && start + docs.count < numFound
        return ArchivePage(items: results, hasNext: hasNext)
    }

    // MARK: Detail

    func fetchDetail(identifier: String) async throws -> Media {
        let trimmed = identifier.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let encoded = trimmed.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
              let url = URL(string: "https://archive.org/metadata/\(encoded)") else {
            throw ArchiveError.notFound
        }

        let data = try await get(url)
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let meta = json["metadata"] as? [String: Any] else {
            throw ArchiveError.decoding
        }

        let title = Self.firstString(meta["title"])?.trimmingCharacters(in: .whitespacesAndNewlines) ?? trimmed
        let overview = Self.descriptionString(meta["description"])
        let year = Self.parseYear(Self.firstString(meta["year"])) ?? Self.parseYear(Self.firstString(meta["date"]))
        let creator = Self.firstString(meta["creator"])?.trimmingCharacters(in: .whitespacesAndNewlines)
        let license = Self.firstString(meta["licenseurl"])?.trimmingCharacters(in: .whitespacesAndNewlines)
        let genres = Self.parseSubjects(meta["subject"])
        let rawFiles = json["files"] as? [[String: Any]] ?? []
        let files = Self.playableFiles(from: rawFiles)

        return Media.makeArchive(
            identifier: trimmed,
            title: title.isEmpty ? trimmed : title,
            overview: overview,
            year: year,
            creator: (creator?.isEmpty == false) ? creator : nil,
            licenseURL: (license?.isEmpty == false) ? license : nil,
            genres: genres,
            files: files.isEmpty ? nil : files
        )
    }

    // MARK: Networking

    private func get(_ url: URL) async throws -> Data {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("Veyra/1.0 (iOS)", forHTTPHeaderField: "User-Agent")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw ArchiveError.network(error.localizedDescription)
        }

        guard let http = response as? HTTPURLResponse else {
            throw ArchiveError.network("The server didn't return a valid response.")
        }
        if http.statusCode == 404 {
            throw ArchiveError.notFound
        }
        guard (200..<300).contains(http.statusCode) else {
            throw ArchiveError.server("Internet Archive returned status \(http.statusCode).")
        }
        return data
    }

    // MARK: Parsing helpers

    /// Removes Lucene query syntax characters so user text can't break the Archive query.
    private static func sanitizedQuery(_ raw: String) -> String {
        let forbidden = CharacterSet(charactersIn: "+-&|!(){}[]^\"~*?:\\/")
        let cleaned = raw.components(separatedBy: forbidden).joined(separator: " ")
        return cleaned.replacingOccurrences(of: " {2,}", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Archive fields can be a String, a number, or an array of strings.
    private static func firstString(_ value: Any?) -> String? {
        if let string = value as? String {
            return string
        }
        if let number = value as? NSNumber {
            return number.stringValue
        }
        if let array = value as? [Any] {
            for element in array {
                if let found = firstString(element), !found.isEmpty {
                    return found
                }
            }
        }
        return nil
    }

    private static func descriptionString(_ value: Any?) -> String? {
        if let string = value as? String {
            let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        }
        if let array = value as? [Any] {
            let parts = array.compactMap { firstString($0)?.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
            let joined = parts.joined(separator: "\n\n").trimmingCharacters(in: .whitespacesAndNewlines)
            return joined.isEmpty ? nil : joined
        }
        return firstString(value)
    }

    private static func parseYear(_ raw: String?) -> Int? {
        guard let raw = raw, !raw.isEmpty else { return nil }
        if let range = raw.range(of: "\\d{4}", options: .regularExpression) {
            return Int(raw[range])
        }
        return nil
    }

    private static func parseSubjects(_ value: Any?) -> [String] {
        let rawParts: [String]
        if let array = value as? [Any] {
            rawParts = array.compactMap { firstString($0) }
        } else if let string = value as? String {
            rawParts = [string]
        } else {
            rawParts = []
        }

        let separators = CharacterSet(charactersIn: ";,")
        var seen = Set<String>()
        var output: [String] = []
        for part in rawParts {
            for piece in part.components(separatedBy: separators) {
                let genre = piece.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !genre.isEmpty, genre.count <= 28 else { continue }
                if seen.insert(genre.lowercased()).inserted {
                    output.append(genre.capitalized)
                }
                if output.count >= 8 { return output }
            }
        }
        return output
    }

    private static func parseDouble(_ value: Any?) -> Double? {
        if let number = value as? NSNumber { return number.doubleValue }
        if let string = value as? String {
            let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
            if let direct = Double(trimmed) { return direct }
            // "hh:mm:ss" or "mm:ss"
            let parts = trimmed.components(separatedBy: ":")
            if parts.count >= 2, parts.allSatisfy({ Double($0) != nil }) {
                var total: Double = 0
                for part in parts {
                    total = total * 60 + (Double(part) ?? 0)
                }
                return total
            }
        }
        return nil
    }

    private static func playableFiles(from rawFiles: [[String: Any]]) -> [ArchiveFile] {
        var seen = Set<String>()
        var collected: [ArchiveFile] = []

        for dict in rawFiles {
            guard let name = firstString(dict["name"])?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty else { continue }
            let lower = name.lowercased()
            guard lower.hasSuffix(".mp4") || lower.hasSuffix(".m4v") || lower.hasSuffix(".mov") else { continue }
            guard !lower.contains("thumb") else { continue }

            let format = firstString(dict["format"])?.trimmingCharacters(in: .whitespacesAndNewlines)
            if let format = format?.lowercased(), format.contains("thumbnail") { continue }

            guard seen.insert(name).inserted else { continue }
            let size = (parseDouble(dict["size"]).map { Int64($0) })
            let length = parseDouble(dict["length"])
            let height = parseDouble(dict["height"]).map { Int($0) }

            collected.append(
                ArchiveFile(
                    name: name,
                    format: (format?.isEmpty == false) ? format : nil,
                    sizeBytes: (size ?? 0) > 0 ? size : nil,
                    lengthSeconds: (length ?? 0) > 0 ? length : nil,
                    height: (height ?? 0) > 0 ? height : nil
                )
            )
        }

        // Prefer h.264 derivatives, then higher resolution, then larger files.
        func score(_ file: ArchiveFile) -> (Int, Int, Int64) {
            let format = (file.format ?? "").lowercased()
            let h264 = format.contains("h.264") || format.contains("h264") ? 1 : 0
            return (h264, file.height ?? 0, file.sizeBytes ?? 0)
        }

        collected.sort { lhs, rhs in
            let l = score(lhs)
            let r = score(rhs)
            if l.0 != r.0 { return l.0 > r.0 }
            if l.1 != r.1 { return l.1 > r.1 }
            return l.2 > r.2
        }

        return Array(collected.prefix(8))
    }
}
