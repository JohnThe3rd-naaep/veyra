import Foundation
import Combine

// MARK: - Errors

enum ExtensionError: LocalizedError {
    case invalidRepositoryURL
    case alreadyAdded
    case invalidRepositoryJSON
    case invalidManifest(String)
    case emptyRepository
    case network(String)
    case server(Int)
    case fileTooLarge

    var errorDescription: String? {
        switch self {
        case .invalidRepositoryURL:
            return "Enter a valid https:// repository URL (http:// is only allowed for localhost)."
        case .alreadyAdded:
            return "That repository has already been added."
        case .invalidRepositoryJSON:
            return "That URL didn't return a valid repository manifest. Expected JSON with a name and an extensions list."
        case .invalidManifest(let reason):
            return "Invalid extension manifest: \(reason)"
        case .emptyRepository:
            return "The repository is valid but doesn't contain any extensions."
        case .network(let message):
            return "Network error: \(message)"
        case .server(let code):
            if code == 404 {
                return "Repository not found (HTTP 404). Check the URL."
            }
            return "The repository server returned HTTP \(code)."
        case .fileTooLarge:
            return "The repository file is too large."
        }
    }
}

// MARK: - Validator

enum ExtensionValidator {
    static let defaultIcon = "puzzlepiece.extension.fill"
    static let iconChoices: [String] = [
        "puzzlepiece.extension.fill", "puzzlepiece.extension", "film.fill", "play.rectangle.fill", "tv.fill",
        "archivebox.fill", "sparkles", "globe", "book.fill", "music.note", "bolt.fill", "star.fill",
        "square.stack.3d.up.fill", "safari.fill"
    ]

    static func validated(_ manifest: ExtensionManifest) throws -> ExtensionManifest {
        let id = manifest.id.trimmingCharacters(in: .whitespacesAndNewlines)
        guard (3...80).contains(id.count), id.contains("."),
              id.range(of: "^[A-Za-z0-9](?:[A-Za-z0-9._-]*[A-Za-z0-9])?$", options: .regularExpression) != nil else {
            throw ExtensionError.invalidManifest("the id \"\(id)\" should look like com.example.name (letters, digits, dots and dashes).")
        }

        let name = manifest.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, name.count <= 60 else {
            throw ExtensionError.invalidManifest("\(id): name is required and must be 60 characters or fewer.")
        }

        let version = manifest.version.trimmingCharacters(in: .whitespacesAndNewlines)
        guard version.range(of: "^\\d+(\\.\\d+){0,3}$", options: .regularExpression) != nil else {
            throw ExtensionError.invalidManifest("\(id): version \"\(version)\" should be numeric like 1.0.0.")
        }

        let description = trimmedOrNil(manifest.description)
        if let description = description, description.count > 800 {
            throw ExtensionError.invalidManifest("\(id): description is limited to 800 characters.")
        }

        let author = trimmedOrNil(manifest.author)
        if let author = author, author.count > 80 {
            throw ExtensionError.invalidManifest("\(id): author is limited to 80 characters.")
        }

        let homepage = trimmedOrNil(manifest.homepage)
        if let homepage = homepage {
            guard let url = URL(string: homepage),
                  let scheme = url.scheme?.lowercased(), (scheme == "https" || (scheme == "http" && (url.host?.lowercased() == "localhost" || url.host?.lowercased() == "127.0.0.1"))),
                  let host = url.host, !host.isEmpty else {
                throw ExtensionError.invalidManifest("\(id): homepage must be a valid http(s) URL.")
            }
        }

        let icon: String
        if let rawIcon = manifest.iconSystemName, iconChoices.contains(rawIcon) {
            icon = rawIcon
        } else {
            icon = defaultIcon
        }

        let rawEndpoints = manifest.endpoints ?? []
        guard rawEndpoints.count <= 20 else {
            throw ExtensionError.invalidManifest("\(id): a manifest can declare at most 20 endpoints.")
        }

        var endpoints: [ExtensionEndpoint] = []
        for (index, raw) in rawEndpoints.enumerated() {
            let endpointName = raw.name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !endpointName.isEmpty, endpointName.count <= 60 else {
                throw ExtensionError.invalidManifest("\(id): endpoint \(index + 1) needs a name (max 60 characters).")
            }

            let method = raw.method.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
            guard method == "GET" || method == "POST" else {
                throw ExtensionError.invalidManifest("\(id): endpoint \"\(endpointName)\" uses unsupported method \"\(raw.method)\" (GET or POST only).")
            }

            let rawTemplate = raw.urlTemplate.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !rawTemplate.isEmpty, rawTemplate.count <= 600,
                  rawTemplate.rangeOfCharacter(from: .whitespacesAndNewlines) == nil else {
                throw ExtensionError.invalidManifest("\(id): endpoint \"\(endpointName)\" needs a URL template without spaces.")
            }

            // Replace {placeholders} with a sample value and make sure the result is a valid http(s) URL.
            let sample = rawTemplate.replacingOccurrences(of: "\\{[A-Za-z0-9_]+\\}", with: "test", options: .regularExpression)
            guard let url = URL(string: sample),
                  let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https",
                  let host = url.host, !host.isEmpty else {
                throw ExtensionError.invalidManifest("\(id): endpoint \"\(endpointName)\" must be an http(s) URL template.")
            }

            let endpointDescription = trimmedOrNil(raw.description)
            if let endpointDescription = endpointDescription, endpointDescription.count > 200 {
                throw ExtensionError.invalidManifest("\(id): endpoint \"\(endpointName)\" description is limited to 200 characters.")
            }

            endpoints.append(
                ExtensionEndpoint(
                    name: endpointName,
                    method: method,
                    urlTemplate: rawTemplate,
                    description: endpointDescription
                )
            )
        }

        return ExtensionManifest(
            id: id,
            name: name,
            version: version,
            description: description,
            author: author,
            homepage: homepage,
            category: manifest.category ?? .other,
            iconSystemName: icon,
            endpoints: endpoints.isEmpty ? nil : endpoints
        )
    }

    private static func trimmedOrNil(_ value: String?) -> String? {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
            return nil
        }
        return trimmed
    }
}

// MARK: - Repository manifest decoding

private struct RepositoryManifestDTO: Codable {
    let name: String?
    let description: String?
    let author: String?
    let version: Int?
    let extensions: [ExtensionManifest]?
    let manifestURLs: [String]?
}

private struct FetchedRepository {
    let name: String
    let description: String?
    let author: String?
    let version: Int?
    let extensions: [ExtensionManifest]
    let catalogueOnly: Bool
}

// MARK: - ExtensionRepositoryManager

final class ExtensionRepositoryManager: ObservableObject {
    static let sampleRepositoryURL = "https://raw.githubusercontent.com/JohnThe3rd-naaep/veyra/main/examples/extension-repo/repository.json"
    static let mangayomiAnimeCatalogueURL = "https://m2k3a.github.io/mangayomi-extensions/anime_index.json"
    static let mangayomiMangaCatalogueURL = "https://m2k3a.github.io/mangayomi-extensions/index.json"
    static let maxRepositoryBytes = 1024 * 1024
    static let maxManifestBytes = 512 * 1024
    static let maxExtensionsPerRepository = 100

    @Published private(set) var repositories: [ExtensionRepository] = []

    private let fileURL: URL
    private let session: URLSession

    init() {
        let fm = FileManager.default
        let base = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first ?? fm.temporaryDirectory
        let directory = base.appendingPathComponent("Veyra", isDirectory: true)
        try? fm.createDirectory(at: directory, withIntermediateDirectories: true)
        fileURL = directory.appendingPathComponent("extensions-repositories.json")

        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 20
        config.timeoutIntervalForResource = 30
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        session = URLSession(configuration: config)

        load()
    }

    // MARK: URL validation

    /// Normalizes a user-entered repository URL. HTTPS is required; plain HTTP is only allowed for localhost.
    static func normalizedRepositoryURL(from raw: String) throws -> URL {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              trimmed.rangeOfCharacter(from: .whitespacesAndNewlines) == nil else {
            throw ExtensionError.invalidRepositoryURL
        }

        let candidate = trimmed.contains("://") ? trimmed : "https://" + trimmed
        guard let url = URL(string: candidate),
              let scheme = url.scheme?.lowercased(),
              let host = url.host?.lowercased(), !host.isEmpty else {
            throw ExtensionError.invalidRepositoryURL
        }

        let isLocal = host == "localhost" || host == "127.0.0.1"
        guard scheme == "https" || (scheme == "http" && isLocal) else {
            throw ExtensionError.invalidRepositoryURL
        }
        return url
    }

    // MARK: Public API

    @discardableResult
    func addRepository(urlString: String) async throws -> ExtensionRepository {
        let url = try Self.normalizedRepositoryURL(from: urlString)
        let normalized = url.absoluteString
        guard !repositories.contains(where: { $0.urlString == normalized }) else {
            throw ExtensionError.alreadyAdded
        }

        let fetched = try await fetchRepository(from: url)
        let repository = ExtensionRepository(
            id: normalized,
            name: fetched.name,
            urlString: normalized,
            description: fetched.description,
            author: fetched.author,
            addedAt: Date(),
            lastRefreshedAt: Date(),
            isEnabled: true,
            formatVersion: fetched.version,
            extensions: fetched.extensions,
            catalogueOnly: fetched.catalogueOnly
        )
        repositories.append(repository)
        repositories.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        save()
        return repository
    }

    @discardableResult
    func refresh(_ id: String) async throws -> ExtensionRepository {
        guard let initial = repositories.first(where: { $0.id == id }),
              let url = URL(string: initial.urlString) else {
            throw ExtensionError.invalidRepositoryURL
        }

        let fetched = try await fetchRepository(from: url)

        // The repository may have been removed while the request was in flight.
        guard let index = repositories.firstIndex(where: { $0.id == id }) else {
            throw ExtensionError.invalidRepositoryURL
        }
        repositories[index].name = fetched.name
        repositories[index].description = fetched.description
        repositories[index].author = fetched.author
        repositories[index].formatVersion = fetched.version
        repositories[index].extensions = fetched.extensions
        repositories[index].catalogueOnly = fetched.catalogueOnly
        repositories[index].lastRefreshedAt = Date()
        save()
        return repositories[index]
    }

    /// Refreshes every repository. Returns human-readable failure messages (empty on full success).
    func refreshAll() async -> [String] {
        var failures: [String] = []
        for repository in repositories {
            do {
                _ = try await refresh(repository.id)
            } catch {
                if Task.isCancelled { break }
                failures.append("\(repository.name): \(error.localizedDescription)")
            }
        }
        return failures
    }

    func remove(_ id: String) {
        repositories.removeAll { $0.id == id }
        save()
    }

    func setEnabled(_ enabled: Bool, for id: String) {
        guard let index = repositories.firstIndex(where: { $0.id == id }) else { return }
        repositories[index].isEnabled = enabled
        save()
    }

    func repository(withID id: String) -> ExtensionRepository? {
        repositories.first { $0.id == id }
    }

    // MARK: Fetching

    private func fetchRepository(from url: URL) async throws -> FetchedRepository {
        let data = try await fetchData(from: url, maxBytes: Self.maxRepositoryBytes)

        // Mangayomi catalogue JSON is metadata for another app's extension runtime.
        // Recognise the known m2k3a catalogues without importing or executing source code.
        let cataloguePath = url.path.lowercased()
        let isMangayomiHost = url.host?.lowercased() == "m2k3a.github.io"
        let isAnimeCatalogue = url.lastPathComponent.lowercased() == "anime_index.json"
        let isMangaAndAnimeCatalogue = isMangayomiHost
            && cataloguePath == "/mangayomi-extensions/index.json"
        if (isAnimeCatalogue || isMangaAndAnimeCatalogue),
           (try? JSONSerialization.jsonObject(with: data)) is [Any] {
            let catalogueName = isAnimeCatalogue
                ? "Mangayomi Anime Catalogue"
                : "Mangayomi Manga & Anime Catalogue"
            let catalogueDescription = isAnimeCatalogue
                ? "Recognised external anime catalogue. Its extension scripts use a different runtime and are not installable in Veyra."
                : "Recognised external manga and anime catalogue. Its extension scripts use a different runtime and are not installable in Veyra."
            return FetchedRepository(
                name: catalogueName,
                description: catalogueDescription,
                author: "m2k3a",
                version: nil,
                extensions: [],
                catalogueOnly: true
            )
        }

        // Stremio add-on manifests are a separate protocol from Veyra's
        // declarative extension repository format. Recognise and describe the
        // manifest without importing add-on code or enabling stream resources.
        if let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let addonID = object["id"] as? String,
           let addonName = object["name"] as? String,
           let addonVersion = object["version"] as? String,
           let resources = object["resources"] as? [Any],
           !addonID.isEmpty, !addonName.isEmpty, !addonVersion.isEmpty {
            let resourceNames = resources.compactMap { item -> String? in
                if let name = item as? String { return name }
                if let descriptor = item as? [String: Any] { return descriptor["name"] as? String }
                return nil
            }
            let supportedResources = resourceNames.filter {
                let value = $0.lowercased()
                return value == "catalog" || value == "meta"
            }
            let hasStreamResource = resourceNames.contains { $0.lowercased() == "stream" }
            let typeNames = (object["types"] as? [String]) ?? []
            let catalogCount = (object["catalogs"] as? [[String: Any]])?.count ?? 0
            let details = [
                "Stremio add-on manifest recognised.",
                supportedResources.isEmpty ? "No catalogue or metadata resources declared." : "Declared catalogue/metadata resources: " + supportedResources.joined(separator: ", ") + ".",
                typeNames.isEmpty ? nil : "Content types: " + typeNames.joined(separator: ", ") + ".",
                catalogCount == 0 ? nil : "\(catalogCount) catalogue definition(s).",
                hasStreamResource ? "Stream resource detected but not enabled in Veyra." : "Stream resources are not enabled in this compatibility layer."
            ].compactMap { $0 }.joined(separator: " ")
            return FetchedRepository(
                name: String(addonName.prefix(60)),
                description: String(details.prefix(800)),
                author: (object["behaviorHints"] as? [String: Any]).flatMap { $0["adult"] as? String }.map { String($0.prefix(80)) },
                version: nil,
                extensions: [],
                catalogueOnly: true
            )
        }

        let dto: RepositoryManifestDTO
        do {
            dto = try JSONDecoder().decode(RepositoryManifestDTO.self, from: data)
        } catch {
            throw ExtensionError.invalidRepositoryJSON
        }

        let rawName = (dto.name ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let name = rawName.isEmpty ? (url.host ?? "Repository") : String(rawName.prefix(60))
        let repoDescription = trimmedOrNil(dto.description)
        let repoAuthor = trimmedOrNil(dto.author)

        var manifests: [ExtensionManifest] = []
        var seenIDs = Set<String>()

        for raw in dto.extensions ?? [] {
            guard manifests.count < Self.maxExtensionsPerRepository else { break }
            let manifest = try ExtensionValidator.validated(raw)
            if seenIDs.insert(manifest.id).inserted {
                manifests.append(manifest)
            }
        }

        for rawPath in dto.manifestURLs ?? [] {
            guard manifests.count < Self.maxExtensionsPerRepository else { break }
            let path = rawPath.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !path.isEmpty else { continue }

            guard let manifestURL = URL(string: path, relativeTo: url)?.absoluteURL,
                  let scheme = manifestURL.scheme?.lowercased(),
                  let host = manifestURL.host?.lowercased(), !host.isEmpty,
                  scheme == "https" || (scheme == "http" && (host == "localhost" || host == "127.0.0.1")) else {
                throw ExtensionError.invalidManifest("manifest URL \"\(path)\" must be an https:// address.")
            }

            let manifestData = try await fetchData(from: manifestURL, maxBytes: Self.maxManifestBytes)
            let decoded: ExtensionManifest
            do {
                decoded = try JSONDecoder().decode(ExtensionManifest.self, from: manifestData)
            } catch {
                throw ExtensionError.invalidManifest("\(path) is not a valid extension manifest.")
            }
            let manifest = try ExtensionValidator.validated(decoded)
            if seenIDs.insert(manifest.id).inserted {
                manifests.append(manifest)
            }
        }

        guard !manifests.isEmpty else {
            throw ExtensionError.emptyRepository
        }

        return FetchedRepository(
            name: name,
            description: repoDescription,
            author: repoAuthor,
            version: dto.version,
            extensions: manifests,
            catalogueOnly: false
        )
    }

    private func fetchData(from url: URL, maxBytes: Int) async throws -> Data {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("Veyra/1.0 (iOS)", forHTTPHeaderField: "User-Agent")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw ExtensionError.network(error.localizedDescription)
        }

        guard let http = response as? HTTPURLResponse else {
            throw ExtensionError.network("The server didn't return a valid response.")
        }
        guard (200..<300).contains(http.statusCode) else {
            throw ExtensionError.server(http.statusCode)
        }
        guard data.count <= maxBytes else {
            throw ExtensionError.fileTooLarge
        }
        return data
    }

    private func trimmedOrNil(_ value: String?) -> String? {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
            return nil
        }
        return trimmed
    }

    // MARK: Persistence

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([ExtensionRepository].self, from: data) else {
            return
        }
        repositories = decoded
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(repositories) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
