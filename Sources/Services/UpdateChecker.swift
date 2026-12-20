import Foundation
import Combine

// MARK: - Model

struct AppUpdate: Identifiable, Equatable {
    /// Remote version string, e.g. "0.9".
    let id: String
    let version: String
    let tag: String
    let title: String
    let notes: String
    let releasePageURL: URL
    /// Direct IPA asset URL on GitHub (preferred for the update button), when the release has one.
    let downloadURL: URL?
    let currentVersion: String
}

// MARK: - Update checker

/// Checks GitHub for the latest Veyra release and exposes an `AppUpdate` when a newer version exists.
/// Uses the public GitHub REST API (no token, one request per launch / foreground at most every 30 minutes).
final class UpdateChecker: ObservableObject {
    static let releasesAPI = URL(string: "https://api.github.com/repos/JohnThe3rd-naaep/veyra/releases/latest")!
    static let skippedVersionKey = "skippedUpdateVersion"
    static let throttleInterval: TimeInterval = 30 * 60

    @Published private(set) var availableUpdate: AppUpdate?
    @Published private(set) var isChecking = false
    /// Message shown in Settings after a manual "Check for Updates".
    @Published private(set) var infoMessage: String?
    @Published private(set) var infoMessageIsError = false
    @Published private(set) var lastCheckedAt: Date?

    private let session: URLSession

    private struct GitHubRelease: Decodable {
        let tagName: String
        let name: String?
        let body: String?
        let htmlURL: String
        let assets: [GitHubAsset]?

        enum CodingKeys: String, CodingKey {
            case tagName = "tag_name"
            case name
            case body
            case htmlURL = "html_url"
            case assets
        }
    }

    private struct GitHubAsset: Decodable {
        let name: String
        let browserDownloadURL: String

        enum CodingKeys: String, CodingKey {
            case name
            case browserDownloadURL = "browser_download_url"
        }
    }

    private enum UpdateError: Error {
        case network
        case server(Int)
        case invalidRelease
    }

    init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 12
        config.timeoutIntervalForResource = 20
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        session = URLSession(configuration: config)
    }

    var currentVersion: String {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "0.0.0"
    }

    /// Fetches the latest GitHub release and compares it with the installed version.
    /// Automatic checks are throttled; `manual` checks (Settings button) always run and set `infoMessage`.
    func checkForUpdates(manual: Bool = false) async {
        if isChecking { return }

        if manual {
            infoMessage = nil
            infoMessageIsError = false
        } else if let last = lastCheckedAt,
                  Date().timeIntervalSince(last) < Self.throttleInterval,
                  availableUpdate == nil {
            return
        }

        isChecking = true
        defer { isChecking = false }

        do {
            var request = URLRequest(url: Self.releasesAPI)
            request.httpMethod = "GET"
            request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
            request.setValue("Veyra/\(currentVersion) (iOS)", forHTTPHeaderField: "User-Agent")

            let data: Data
            let response: URLResponse
            do {
                (data, response) = try await session.data(for: request)
            } catch {
                throw UpdateError.network
            }

            guard let http = response as? HTTPURLResponse else { throw UpdateError.network }
            guard (200..<300).contains(http.statusCode) else { throw UpdateError.server(http.statusCode) }

            let release: GitHubRelease
            do {
                release = try JSONDecoder().decode(GitHubRelease.self, from: data)
            } catch {
                throw UpdateError.invalidRelease
            }

            lastCheckedAt = Date()

            guard let remoteVersion = Self.normalizedVersion(release.tagName), !remoteVersion.isEmpty else {
                throw UpdateError.invalidRelease
            }

            let current = currentVersion
            guard ExtensionVersion.compare(remoteVersion, current) == .orderedDescending else {
                availableUpdate = nil
                if manual {
                    infoMessage = "You're on the latest version (\(current))."
                    infoMessageIsError = false
                }
                return
            }

            // The user chose "Skip This Version" for this exact release.
            if UserDefaults.standard.string(forKey: Self.skippedVersionKey) == remoteVersion {
                availableUpdate = nil
                if manual {
                    infoMessage = "Version \(remoteVersion) is available on GitHub (you chose to skip it)."
                    infoMessageIsError = false
                }
                return
            }

            guard let pageURL = URL(string: release.htmlURL) else {
                throw UpdateError.invalidRelease
            }
            let ipaAsset = release.assets?.first { $0.name.lowercased().hasSuffix(".ipa") }
            let downloadURL = ipaAsset.flatMap { URL(string: $0.browserDownloadURL) }

            let trimmedName = release.name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let title = trimmedName.isEmpty ? "Veyra \(remoteVersion)" : trimmedName

            availableUpdate = AppUpdate(
                id: remoteVersion,
                version: remoteVersion,
                tag: release.tagName,
                title: title,
                notes: release.body ?? "",
                releasePageURL: pageURL,
                downloadURL: downloadURL,
                currentVersion: current
            )
            if manual {
                infoMessage = "Version \(remoteVersion) is available — opening the update prompt."
                infoMessageIsError = false
            }
        } catch {
            if manual {
                infoMessage = "Couldn't check for updates right now. Check your connection and try again."
                infoMessageIsError = true
            }
        }
    }

    /// Hides the popup for this session; it will show again on the next launch.
    func dismissForNow() {
        availableUpdate = nil
    }

    /// Hides the popup and stops prompting for this exact version (newer versions still prompt).
    func skip(_ update: AppUpdate) {
        UserDefaults.standard.set(update.version, forKey: Self.skippedVersionKey)
        availableUpdate = nil
        infoMessage = "Skipped \(update.version). You can still download it from GitHub any time."
        infoMessageIsError = false
    }

    func clearInfoMessage() {
        infoMessage = nil
    }

    /// "v0.9" / "0.9.0" -> "0.9" / "0.9.0" (keeps numeric dots only).
    static func normalizedVersion(_ tag: String) -> String? {
        var value = tag.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if value.hasPrefix("v") {
            value.removeFirst()
        }
        guard value.first?.isNumber == true else { return nil }
        let filtered = String(value.filter { $0.isNumber || $0 == "." })
        return filtered.isEmpty ? nil : filtered
    }
}
