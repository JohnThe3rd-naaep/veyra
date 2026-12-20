import Foundation
import Combine

// MARK: - Model

/// A streaming site saved as a *search URL template* (no executable code).
/// Veyra uses it only to open the site's own search results in the in-app browser.
struct StreamingProvider: Codable, Hashable, Identifiable {
    var id: UUID
    var name: String
    var baseURL: String
    var searchTemplate: String
    var systemImage: String

    var baseHost: String? {
        guard let host = URL(string: baseURL)?.host?.lowercased() else { return nil }
        return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
    }

    var displayHost: String {
        baseHost ?? baseURL
    }

    /// Builds the search URL for an anime title. Returns nil if the template can't make a valid http(s) URL.
    func searchURL(for title: String) -> URL? {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let safeTitle = trimmedTitle.isEmpty ? "anime" : trimmedTitle
        let encoded = safeTitle.addingPercentEncoding(withAllowedCharacters: ProviderStore.queryAllowed) ?? safeTitle
        let filled = searchTemplate.replacingOccurrences(of: "{title}", with: encoded)
        guard let url = URL(string: filled),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              let host = url.host, !host.isEmpty else { return nil }
        return url
    }
}

// MARK: - Validation

enum ProviderValidationError: LocalizedError, Equatable {
    case emptyName
    case nameTooLong
    case duplicateName
    case invalidBaseURL
    case missingTitlePlaceholder
    case invalidSearchTemplate
    case limitReached

    var errorDescription: String? {
        switch self {
        case .emptyName:
            return "Give the provider a name."
        case .nameTooLong:
            return "Keep the name under 48 characters."
        case .duplicateName:
            return "You already have a provider with that name."
        case .invalidBaseURL:
            return "Base URL must be a valid http:// or https:// address, like https://www.crunchyroll.com."
        case .missingTitlePlaceholder:
            return "The search URL template must contain {title} — that's where the anime's name goes."
        case .invalidSearchTemplate:
            return "Search URL template must be a valid http:// or https:// address containing {title}."
        case .limitReached:
            return "You've reached the limit of \(ProviderStore.maxProviders) providers."
        }
    }
}

enum ProviderValidator {
    /// Returns an http(s) URL, adding https:// when the scheme is missing.
    static func normalizedWebURL(_ raw: String) -> URL? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              trimmed.rangeOfCharacter(from: .whitespacesAndNewlines) == nil else { return nil }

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

    static func validatedProvider(
        id: UUID,
        name: String,
        baseURL: String,
        searchTemplate: String,
        systemImage: String,
        existing: [StreamingProvider],
        editingID: UUID?
    ) -> Result<StreamingProvider, ProviderValidationError> {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return .failure(.emptyName) }
        guard trimmedName.count <= 48 else { return .failure(.nameTooLong) }

        if existing.contains(where: { $0.id != editingID && $0.name.lowercased() == trimmedName.lowercased() }) {
            return .failure(.duplicateName)
        }

        guard let base = normalizedWebURL(baseURL) else {
            return .failure(.invalidBaseURL)
        }
        var normalizedBase = base.absoluteString
        while normalizedBase.hasSuffix("/") {
            normalizedBase.removeLast()
        }

        let template = searchTemplate.trimmingCharacters(in: .whitespacesAndNewlines)
        guard template.contains("{title}") else {
            return .failure(.missingTitlePlaceholder)
        }
        guard template.rangeOfCharacter(from: .whitespacesAndNewlines) == nil else {
            return .failure(.invalidSearchTemplate)
        }

        let lowerTemplate = template.lowercased()
        guard lowerTemplate.hasPrefix("http://") || lowerTemplate.hasPrefix("https://") else {
            return .failure(.invalidSearchTemplate)
        }

        let testTitle = "test".addingPercentEncoding(withAllowedCharacters: ProviderStore.queryAllowed) ?? "test"
        let filled = template.replacingOccurrences(of: "{title}", with: testTitle)
        guard let testURL = URL(string: filled),
              let scheme = testURL.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              let host = testURL.host, !host.isEmpty else {
            return .failure(.invalidSearchTemplate)
        }
        guard testURL.absoluteString.rangeOfCharacter(from: .whitespacesAndNewlines) == nil else {
            return .failure(.invalidSearchTemplate)
        }

        let icon = ProviderStore.iconChoices.contains(systemImage) ? systemImage : ProviderStore.defaultIcon
        return .success(
            StreamingProvider(
                id: id,
                name: trimmedName,
                baseURL: normalizedBase,
                searchTemplate: template,
                systemImage: icon
            )
        )
    }
}

// MARK: - Import / export models

struct ProviderImportEntry: Codable {
    var name: String?
    var baseURL: String?
    var searchTemplate: String?
    var systemImage: String?
}

struct ProviderImportSummary {
    var added: Int
    var skipped: Int
    var problems: [String]
}

enum ProviderImportError: LocalizedError {
    case fileTooLarge
    case invalidJSON
    case noProviders

    var errorDescription: String? {
        switch self {
        case .fileTooLarge:
            return "That file is too large to be a providers pack (limit is 512 KB)."
        case .invalidJSON:
            return "That isn't a valid providers pack. Expected JSON like {\"version\": 1, \"providers\": [ … ]} or a plain array of providers."
        case .noProviders:
            return "The pack doesn't contain any providers."
        }
    }
}

// MARK: - Store

final class ProviderStore: ObservableObject {
    static let iconChoices: [String] = [
        "safari.fill", "globe", "play.rectangle.fill", "play.circle.fill", "tv.fill",
        "film.fill", "sparkles", "star.fill", "bolt.fill", "heart.fill"
    ]
    static let defaultIcon = "safari.fill"
    static let maxProviders = 60
    static let maxImportBytes = 512 * 1024

    /// RFC 3986 unreserved characters — safe in both URL paths and query values.
    static let queryAllowed = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")

    struct DefaultProvider {
        let name: String
        let baseURL: String
        let searchTemplate: String
        let systemImage: String
    }

    /// Search URL formats verified to resolve to real search pages.
    /// They are ordinary editable entries, not special-cased built-ins.
    static let defaultProviders: [DefaultProvider] = [
        DefaultProvider(
            name: "Crunchyroll",
            baseURL: "https://www.crunchyroll.com",
            searchTemplate: "https://www.crunchyroll.com/search?q={title}",
            systemImage: "play.rectangle.fill"
        ),
        DefaultProvider(
            name: "Netflix",
            baseURL: "https://www.netflix.com",
            searchTemplate: "https://www.netflix.com/search?q={title}",
            systemImage: "tv.fill"
        ),
        DefaultProvider(
            name: "HIDIVE",
            baseURL: "https://www.hidive.com",
            searchTemplate: "https://www.hidive.com/search?q={title}",
            systemImage: "play.rectangle.fill"
        ),
        DefaultProvider(
            name: "Prime Video",
            baseURL: "https://www.primevideo.com",
            searchTemplate: "https://www.primevideo.com/search?phrase={title}",
            systemImage: "play.circle.fill"
        ),
        DefaultProvider(
            name: "Tubi",
            baseURL: "https://tubitv.com",
            searchTemplate: "https://tubitv.com/search/{title}",
            systemImage: "play.rectangle.fill"
        ),
        DefaultProvider(
            name: "YouTube",
            baseURL: "https://www.youtube.com",
            searchTemplate: "https://www.youtube.com/results?search_query={title}",
            systemImage: "play.rectangle.fill"
        ),
        DefaultProvider(
            name: "Bilibili",
            baseURL: "https://www.bilibili.tv",
            searchTemplate: "https://www.bilibili.tv/en/search-result?q={title}",
            systemImage: "play.rectangle.fill"
        ),
        DefaultProvider(
            name: "iQIYI",
            baseURL: "https://www.iq.com",
            searchTemplate: "https://www.iq.com/search?query={title}",
            systemImage: "play.rectangle.fill"
        ),
        DefaultProvider(
            name: "RetroCrush",
            baseURL: "https://www.retrocrush.tv",
            searchTemplate: "https://www.retrocrush.tv/find?q={title}",
            systemImage: "film.fill"
        )
    ]

    @Published private(set) var providers: [StreamingProvider] = []
    @Published private(set) var exportFileURL: URL?

    private let fileURL: URL
    private let exportURL: URL

    private struct ExportPack: Codable {
        var version: Int
        var providers: [StreamingProvider]
    }

    private struct ImportPack: Codable {
        var version: Int?
        var providers: [ProviderImportEntry]?
    }

    init() {
        let fm = FileManager.default
        let base = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first ?? fm.temporaryDirectory
        let directory = base.appendingPathComponent("Veyra", isDirectory: true)
        try? fm.createDirectory(at: directory, withIntermediateDirectories: true)
        fileURL = directory.appendingPathComponent("providers.json")
        exportURL = fm.temporaryDirectory.appendingPathComponent("veyra-providers.json")

        if let data = try? Data(contentsOf: fileURL),
           let saved = try? JSONDecoder().decode([StreamingProvider].self, from: data) {
            providers = saved
        } else {
            providers = ProviderStore.makeDefaultProviders()
        }
        save()
    }

    // MARK: Queries

    /// Finds a saved provider whose base host matches the given URL's host.
    func provider(matching url: URL) -> StreamingProvider? {
        guard let rawHost = url.host?.lowercased() else { return nil }
        let host = rawHost.hasPrefix("www.") ? String(rawHost.dropFirst(4)) : rawHost
        return providers.first { provider in
            guard let baseHost = provider.baseHost, !baseHost.isEmpty else { return false }
            return host == baseHost || host.hasSuffix("." + baseHost)
        }
    }

    // MARK: Mutations

    func upsert(
        id: UUID,
        name: String,
        baseURL: String,
        searchTemplate: String,
        systemImage: String,
        isNew: Bool
    ) -> Result<StreamingProvider, ProviderValidationError> {
        let alreadyExists = providers.contains { $0.id == id }
        if isNew && !alreadyExists && providers.count >= ProviderStore.maxProviders {
            return .failure(.limitReached)
        }

        let editingID: UUID? = alreadyExists ? id : nil
        let validation = ProviderValidator.validatedProvider(
            id: id,
            name: name,
            baseURL: baseURL,
            searchTemplate: searchTemplate,
            systemImage: systemImage,
            existing: providers,
            editingID: editingID
        )

        switch validation {
        case .failure(let error):
            return .failure(error)
        case .success(let provider):
            if let index = providers.firstIndex(where: { $0.id == id }) {
                providers[index] = provider
            } else {
                providers.append(provider)
            }
            save()
            return .success(provider)
        }
    }

    func delete(_ id: UUID) {
        providers.removeAll { $0.id == id }
        save()
    }

    /// Adds any of the default providers that aren't already present (matched by name).
    @discardableResult
    func restoreDefaults() -> Int {
        var added = 0
        for item in ProviderStore.defaultProviders {
            guard providers.count < ProviderStore.maxProviders else { break }
            let result = ProviderValidator.validatedProvider(
                id: UUID(),
                name: item.name,
                baseURL: item.baseURL,
                searchTemplate: item.searchTemplate,
                systemImage: item.systemImage,
                existing: providers,
                editingID: nil
            )
            if case .success(let provider) = result {
                providers.append(provider)
                added += 1
            }
        }
        if added > 0 {
            save()
        }
        return added
    }

    // MARK: Import

    func importProviders(from data: Data) throws -> ProviderImportSummary {
        guard data.count <= ProviderStore.maxImportBytes else {
            throw ProviderImportError.fileTooLarge
        }

        let decoder = JSONDecoder()
        let entries: [ProviderImportEntry]

        if let pack = try? decoder.decode(ImportPack.self, from: data), let list = pack.providers {
            entries = list
        } else if let list = try? decoder.decode([ProviderImportEntry].self, from: data) {
            entries = list
        } else {
            throw ProviderImportError.invalidJSON
        }

        guard !entries.isEmpty else {
            throw ProviderImportError.noProviders
        }

        var added = 0
        var skipped = 0
        var problems: [String] = []

        for (index, entry) in entries.enumerated() {
            if providers.count >= ProviderStore.maxProviders {
                skipped += entries.count - index
                problems.append("Provider limit reached (\(ProviderStore.maxProviders)); remaining entries were skipped.")
                break
            }

            let rawName = (entry.name ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let label = rawName.isEmpty ? "Entry \(index + 1)" : rawName

            guard let name = entry.name, let baseURL = entry.baseURL, let searchTemplate = entry.searchTemplate else {
                skipped += 1
                problems.append("\(label): needs name, baseURL and searchTemplate.")
                continue
            }

            let result = ProviderValidator.validatedProvider(
                id: UUID(),
                name: name,
                baseURL: baseURL,
                searchTemplate: searchTemplate,
                systemImage: entry.systemImage ?? ProviderStore.defaultIcon,
                existing: providers,
                editingID: nil
            )

            switch result {
            case .success(let provider):
                providers.append(provider)
                added += 1
            case .failure(let error):
                skipped += 1
                problems.append("\(label): \(error.errorDescription ?? "Invalid entry.")")
            }
        }

        if added > 0 {
            save()
        }

        return ProviderImportSummary(added: added, skipped: skipped, problems: problems)
    }

    // MARK: Persistence

    private static func makeDefaultProviders() -> [StreamingProvider] {
        defaultProviders.map { item in
            StreamingProvider(
                id: UUID(),
                name: item.name,
                baseURL: item.baseURL,
                searchTemplate: item.searchTemplate,
                systemImage: item.systemImage
            )
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(providers) {
            try? data.write(to: fileURL, options: .atomic)
        }

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        guard let packData = try? encoder.encode(ExportPack(version: 1, providers: providers)) else {
            exportFileURL = nil
            return
        }
        if (try? packData.write(to: exportURL, options: .atomic)) != nil {
            exportFileURL = exportURL
        } else {
            exportFileURL = nil
        }
    }
}
