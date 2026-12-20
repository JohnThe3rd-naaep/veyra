import Foundation

// MARK: - Category

enum ExtensionCategory: String, Codable, CaseIterable, Identifiable {
    case catalog
    case streaming
    case metadata
    case tools
    case other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .catalog: return "Catalog"
        case .streaming: return "Streaming"
        case .metadata: return "Metadata"
        case .tools: return "Tools"
        case .other: return "Other"
        }
    }

    var systemImage: String {
        switch self {
        case .catalog: return "square.grid.2x2.fill"
        case .streaming: return "play.rectangle.fill"
        case .metadata: return "film.fill"
        case .tools: return "wrench.and.screwdriver.fill"
        case .other: return "puzzlepiece.extension.fill"
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = ((try? container.decode(String.self)) ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        self = ExtensionCategory(rawValue: raw) ?? .other
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}

// MARK: - Endpoint

/// A declarative API endpoint definition stored inside an extension manifest.
struct ExtensionEndpoint: Codable, Hashable, Identifiable {
    var name: String
    var method: String
    var urlTemplate: String
    var description: String?

    var id: String { "\(method.uppercased()) \(name)" }
}

// MARK: - Manifest

/// A declarative provider package. Manifests are pure JSON data: metadata plus endpoint definitions.
struct ExtensionManifest: Codable, Hashable, Identifiable {
    var id: String
    var name: String
    var version: String
    var description: String?
    var author: String?
    var homepage: String?
    var category: ExtensionCategory?
    var iconSystemName: String?
    var endpoints: [ExtensionEndpoint]?

    var displayCategory: ExtensionCategory { category ?? .other }
    var displayIcon: String { iconSystemName ?? ExtensionValidator.defaultIcon }
}

// MARK: - Repository

struct ExtensionRepository: Codable, Hashable, Identifiable {
    /// Normalized repository manifest URL.
    var id: String
    var name: String
    var urlString: String
    var description: String?
    var author: String?
    var addedAt: Date
    var lastRefreshedAt: Date?
    var isEnabled: Bool
    var formatVersion: Int?
    var extensions: [ExtensionManifest]
    /// True when the URL is a recognised external catalogue whose executable source format Veyra cannot run.
    var catalogueOnly: Bool = false
}

// MARK: - Installed extension

struct InstalledExtension: Codable, Hashable, Identifiable {
    var id: String
    var manifest: ExtensionManifest
    var repositoryID: String?
    var repositoryName: String?
    var installedAt: Date
    var isEnabled: Bool
}

// MARK: - Status

enum ExtensionInstallationStatus: Equatable {
    case notInstalled
    case installed
    case updateAvailable(availableVersion: String)

    var isInstalled: Bool {
        switch self {
        case .notInstalled: return false
        case .installed, .updateAvailable: return true
        }
    }

    var title: String {
        switch self {
        case .notInstalled: return "Not installed"
        case .installed: return "Installed"
        case .updateAvailable(let version): return "Update \(version)"
        }
    }
}

// MARK: - Aggregated listings

/// An extension offered by an enabled repository, de-duplicated across repositories.
struct AvailableExtension: Hashable, Identifiable {
    let manifest: ExtensionManifest
    let repository: ExtensionRepository
    /// Names of other repositories that also offer the same extension id.
    let duplicateRepositoryNames: [String]

    var id: String { manifest.id }
}

/// A newer version of an installed extension found in a repository.
struct ExtensionUpdate: Hashable, Identifiable {
    let manifest: ExtensionManifest
    let repository: ExtensionRepository

    var id: String { manifest.id }
}

// MARK: - Version comparison

enum ExtensionVersion {
    /// Numeric comparison ("1.2" < "1.10", "2.0" > "1.9.9"). Non-numeric suffixes are ignored per component.
    static func compare(_ lhs: String, _ rhs: String) -> ComparisonResult {
        let left = components(lhs)
        let right = components(rhs)
        let count = max(left.count, right.count)
        for index in 0..<count {
            let l = index < left.count ? left[index] : 0
            let r = index < right.count ? right[index] : 0
            if l != r {
                return l < r ? .orderedAscending : .orderedDescending
            }
        }
        return .orderedSame
    }

    static func isNewer(_ candidate: String, than installed: String) -> Bool {
        compare(candidate, installed) == .orderedDescending
    }

    private static func components(_ version: String) -> [Int] {
        let parts = version.split(separator: ".").map { part -> Int in
            let digits = part.prefix { $0.isNumber }
            return Int(String(digits)) ?? 0
        }
        return parts.isEmpty ? [0] : parts
    }
}
