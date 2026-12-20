import Foundation
import Combine

/// Manages installed declarative extensions (install, uninstall, enable/disable, updates, duplicates).
final class ExtensionManager: ObservableObject {
    @Published private(set) var installed: [InstalledExtension] = []

    private let fileURL: URL

    init() {
        let fm = FileManager.default
        let base = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first ?? fm.temporaryDirectory
        let directory = base.appendingPathComponent("Veyra", isDirectory: true)
        try? fm.createDirectory(at: directory, withIntermediateDirectories: true)
        fileURL = directory.appendingPathComponent("extensions-installed.json")
        load()
    }

    // MARK: Queries

    func installedExtension(for id: String) -> InstalledExtension? {
        installed.first { $0.id == id }
    }

    var sortedInstalled: [InstalledExtension] {
        installed.sorted { $0.manifest.name.localizedCaseInsensitiveCompare($1.manifest.name) == .orderedAscending }
    }

    /// Installation state of an available manifest compared to what is installed.
    func status(for manifest: ExtensionManifest) -> ExtensionInstallationStatus {
        guard let current = installedExtension(for: manifest.id) else {
            return .notInstalled
        }
        if ExtensionVersion.isNewer(manifest.version, than: current.manifest.version) {
            return .updateAvailable(availableVersion: manifest.version)
        }
        return .installed
    }

    /// Flattens every enabled repository into one de-duplicated list.
    /// When the same extension id is offered by multiple repositories, the highest version wins and
    /// the other repository names are reported in `duplicateRepositoryNames`.
    func availableExtensions(from repositories: [ExtensionRepository]) -> [AvailableExtension] {
        var best: [String: (manifest: ExtensionManifest, repository: ExtensionRepository, duplicates: Set<String>)] = [:]

        for repository in repositories where repository.isEnabled {
            for manifest in repository.extensions {
                if var existing = best[manifest.id] {
                    var duplicates = existing.duplicates
                    if existing.repository.id != repository.id {
                        duplicates.insert(existing.repository.name)
                        duplicates.insert(repository.name)
                    }
                    if ExtensionVersion.compare(manifest.version, existing.manifest.version) == .orderedDescending {
                        best[manifest.id] = (manifest, repository, duplicates)
                    } else {
                        existing.duplicates = duplicates
                        best[manifest.id] = existing
                    }
                } else {
                    best[manifest.id] = (manifest, repository, [])
                }
            }
        }

        return best.values
            .map { entry in
                AvailableExtension(
                    manifest: entry.manifest,
                    repository: entry.repository,
                    duplicateRepositoryNames: entry.duplicates.sorted()
                )
            }
            .sorted { $0.manifest.name.localizedCaseInsensitiveCompare($1.manifest.name) == .orderedAscending }
    }

    /// Newest available version of an extension id across enabled repositories, if any.
    func latestAvailable(for id: String, in repositories: [ExtensionRepository]) -> ExtensionUpdate? {
        var best: ExtensionUpdate?
        for repository in repositories where repository.isEnabled {
            guard let manifest = repository.extensions.first(where: { $0.id == id }) else { continue }
            if let current = best {
                if ExtensionVersion.compare(manifest.version, current.manifest.version) == .orderedDescending {
                    best = ExtensionUpdate(manifest: manifest, repository: repository)
                }
            } else {
                best = ExtensionUpdate(manifest: manifest, repository: repository)
            }
        }
        return best
    }

    // MARK: Mutations

    /// Installs a manifest, or updates it in place if it is already installed (keeping enabled state and install date).
    func install(_ manifest: ExtensionManifest, repository: ExtensionRepository) {
        let existing = installedExtension(for: manifest.id)
        let record = InstalledExtension(
            id: manifest.id,
            manifest: manifest,
            repositoryID: repository.id,
            repositoryName: repository.name,
            installedAt: existing?.installedAt ?? Date(),
            isEnabled: existing?.isEnabled ?? true
        )
        upsert(record)
    }

    func updateInstalled(_ installed: InstalledExtension, using update: ExtensionUpdate) {
        install(update.manifest, repository: update.repository)
    }

    func uninstall(_ id: String) {
        installed.removeAll { $0.id == id }
        save()
    }

    func setEnabled(_ enabled: Bool, for id: String) {
        guard let index = installed.firstIndex(where: { $0.id == id }) else { return }
        installed[index].isEnabled = enabled
        save()
    }

    // MARK: Persistence

    private func upsert(_ record: InstalledExtension) {
        if let index = installed.firstIndex(where: { $0.id == record.id }) {
            installed[index] = record
        } else {
            installed.append(record)
        }
        installed.sort { $0.manifest.name.localizedCaseInsensitiveCompare($1.manifest.name) == .orderedAscending }
        save()
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([InstalledExtension].self, from: data) else {
            return
        }
        installed = decoded
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(installed) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
