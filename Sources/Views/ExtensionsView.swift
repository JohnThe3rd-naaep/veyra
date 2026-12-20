import SwiftUI

// MARK: - Local UI helpers

private enum ExtensionsTab: String, CaseIterable, Identifiable {
    case available = "Available"
    case installed = "Installed"
    case repositories = "Repositories"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .available: return "square.grid.2x2.fill"
        case .installed: return "checkmark.circle.fill"
        case .repositories: return "externaldrive.fill"
        }
    }
}

private struct ExtensionDetailRequest: Identifiable {
    let id = UUID()
    let manifest: ExtensionManifest
    let repositoryID: String?
    let repositoryName: String?
    let duplicateRepositoryNames: [String]
}

private func extensionIconView(_ icon: String, size: CGFloat = 40) -> some View {
    Image(systemName: icon)
        .font(.system(size: size * 0.42, weight: .semibold))
        .foregroundStyle(Color.vLilac)
        .frame(width: size, height: size)
        .background(Color.vPurple.opacity(0.16), in: RoundedRectangle(cornerRadius: size * 0.26, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
                .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
        )
}

private func versionPillView(_ version: String, tint: Color = .vLilac) -> some View {
    Text("v\(version)")
        .font(.system(size: 9.5, weight: .heavy, design: .monospaced))
        .foregroundStyle(tint)
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(tint.opacity(0.14), in: Capsule())
        .overlay(Capsule().strokeBorder(tint.opacity(0.3), lineWidth: 1))
}

private struct RowActionButton: View {
    let title: String
    let icon: String
    var prominent: Bool = false
    var destructive: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 9, weight: .bold))
                Text(title)
                    .font(.system(size: 11.5, weight: .bold))
                    .lineLimit(1)
            }
            .foregroundStyle(foreground)
            .padding(.horizontal, 11)
            .padding(.vertical, 7)
            .background {
                if prominent {
                    Capsule().fill(VGradient.accentHorizontal)
                } else if destructive {
                    Capsule().fill(Color.vDanger.opacity(0.12))
                } else {
                    Capsule().fill(Color.vPurple.opacity(0.22))
                }
            }
            .overlay(
                Capsule().strokeBorder(
                    prominent ? Color.white.opacity(0.2) : (destructive ? Color.vDanger.opacity(0.35) : Color.vStrokeStrong),
                    lineWidth: 1
                )
            )
            .shadow(color: prominent ? Color.vPurple.opacity(0.4) : Color.clear, radius: 8, x: 0, y: 3)
        }
        .buttonStyle(.plain)
    }

    private var foreground: Color {
        if prominent { return .white }
        if destructive { return .vDanger }
        return .vLavender
    }
}

private func messageBannerView(_ text: String, error: Bool) -> some View {
    HStack(alignment: .top, spacing: 8) {
        Image(systemName: error ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
            .font(.system(size: 13, weight: .bold))
            .foregroundStyle(error ? Color.vDanger : Color.vSuccess)
            .padding(.top, 1)
        Text(text)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(error ? Color.vDanger : Color.vText)
            .lineSpacing(2)
            .fixedSize(horizontal: false, vertical: true)
    }
    .padding(12)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(
        (error ? Color.vDanger : Color.vSuccess).opacity(0.12),
        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
    )
}

// MARK: - Extensions sheet

struct ExtensionsSheet: View {
    @EnvironmentObject private var repoManager: ExtensionRepositoryManager
    @EnvironmentObject private var extensionManager: ExtensionManager
    @Environment(\.dismiss) private var dismiss

    @State private var tab: ExtensionsTab = .available
    @State private var showAddRepository = false
    @State private var detailRequest: ExtensionDetailRequest?
    @State private var bannerText: String?
    @State private var bannerIsError = false
    @State private var isRefreshing = false
    @State private var refreshingRepositoryIDs = Set<String>()
    @State private var pendingRemoval: ExtensionRepository?
    @State private var webURL: WebURL?

    private var available: [AvailableExtension] {
        extensionManager.availableExtensions(from: repoManager.repositories)
    }

    private var removeDialogBinding: Binding<Bool> {
        Binding(
            get: { pendingRemoval != nil },
            set: { newValue in
                if !newValue { pendingRemoval = nil }
            }
        )
    }

    var body: some View {
        ZStack {
            VeyraBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    infoCard
                    tabPicker
                    actionRow

                    if let bannerText = bannerText {
                        messageBannerView(bannerText, error: bannerIsError)
                    }

                    tabContent
                    footnote
                }
                .padding(18)
                .padding(.bottom, 16)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Color.vBackground)
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showAddRepository) {
            AddRepositorySheet { name, count in
                tab = .available
                let suffix = count == 1 ? "1 extension" : "\(count) extensions"
                showBanner("Added \(name) with \(suffix).", error: false)
            }
        }
        .sheet(item: $detailRequest) { request in
            ExtensionDetailSheet(request: request)
        }
        .sheet(item: $webURL) { item in
            SafariView(url: item.url)
                .ignoresSafeArea()
        }
        .confirmationDialog(
            "Remove repository?",
            isPresented: removeDialogBinding,
            titleVisibility: .visible,
            presenting: pendingRemoval
        ) { repository in
            Button("Remove \(repository.name)", role: .destructive) {
                repoManager.remove(repository.id)
                showBanner("Removed \(repository.name). Installed extensions from it stay installed.", error: false)
            }
            Button("Cancel", role: .cancel) {}
        } message: { _ in
            Text("Its extensions disappear from Available. Extensions you already installed stay on your device.")
        }
    }

    // MARK: Header & info

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Extensions")
                    .font(.system(size: 24, weight: .black))
                    .foregroundStyle(Color.vText)
                Text("Declarative provider packages from GitHub repositories")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(Color.vTextTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            CircleIconButton(systemName: "xmark", size: 34) {
                dismiss()
            }
            .accessibilityLabel("Close")
        }
    }

    private var infoCard: some View {
        GlowCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    ZStack {
                        Circle()
                            .fill(VGradient.accent)
                            .frame(width: 34, height: 34)
                            
                        Image(systemName: "puzzlepiece.extension.fill")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.white)
                    }
                    Text("What are extensions?")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Color.vText)
                }

                Text("Extensions are plain JSON manifests: metadata plus API endpoint definitions. Add a repository URL, browse the extensions it offers, and install them as declarative packages. Veyra never executes downloaded code.")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(Color.vTextSecondary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)

                Text("\(repoManager.repositories.count) repositor\(repoManager.repositories.count == 1 ? "y" : "ies")  •  \(available.count) available  •  \(extensionManager.installed.count) installed")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(Color.vLilac)
            }
        }
    }

    // MARK: Tabs & actions

    private var tabPicker: some View {
        HStack(spacing: 4) {
            tabButton(.available, count: available.count)
            tabButton(.installed, count: extensionManager.installed.count)
            tabButton(.repositories, count: repoManager.repositories.count)
        }
        .padding(4)
        .background(Color.white.opacity(0.06), in: Capsule())
        .overlay(Capsule().strokeBorder(Color.white.opacity(0.14), lineWidth: 1))
    }

    private func tabButton(_ target: ExtensionsTab, count: Int) -> some View {
        let isSelected = tab == target
        return Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                tab = target
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: target.icon)
                    .font(.system(size: 10, weight: .bold))
                Text("\(target.rawValue) \(count)")
                    .font(.system(size: 12, weight: .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundStyle(isSelected ? Color.white : Color.vTextSecondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 9)
            .background {
                if isSelected {
                    Capsule()
                        .fill(VGradient.accentHorizontal)
                        .shadow(color: Color.vPurple.opacity(0.45), radius: 8, x: 0, y: 3)
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private var actionRow: some View {
        HStack(spacing: 10) {
            Button {
                showAddRepository = true
            } label: {
                HStack(spacing: 7) {
                    Image(systemName: "plus")
                    Text("Add Repository")
                }
            }
            .buttonStyle(PrimaryGlowButtonStyle())

            Button {
                refreshAll()
            } label: {
                HStack(spacing: 7) {
                    if isRefreshing {
                        ProgressView()
                            .progressViewStyle(.circular)
                            .tint(Color.vLilac)
                            .scaleEffect(0.7)
                    } else {
                        Image(systemName: "arrow.clockwise")
                    }
                    Text(isRefreshing ? "Refreshing…" : "Refresh")
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
            .buttonStyle(SecondaryButtonStyle())
            .disabled(isRefreshing || repoManager.repositories.isEmpty)
            .opacity((isRefreshing || repoManager.repositories.isEmpty) ? 0.5 : 1)
        }
    }

    // MARK: Tab content

    @ViewBuilder
    private var tabContent: some View {
        switch tab {
        case .available:
            availableContent
        case .installed:
            installedContent
        case .repositories:
            repositoriesContent
        }
    }

    @ViewBuilder
    private var availableContent: some View {
        if repoManager.repositories.isEmpty {
            EmptyStateView(
                icon: "puzzlepiece.extension",
                title: "No repositories yet",
                message: "Add a URL that hosts a Veyra repository.json, or start with the sample repository hosted in Veyra's GitHub repo. It lists three sample extensions for testing.",
                actionTitle: "Add Sample Repository",
                action: { addSampleRepository() }
            )
        } else if available.isEmpty {
            EmptyStateView(
                icon: "tray",
                title: "No extensions available",
                message: "Every repository is disabled or none of them list extensions. Enable a repository in the Repositories tab, or pull to refresh."
            )
        } else {
            LazyVStack(spacing: 10) {
                ForEach(available) { item in
                    AvailableExtensionRow(
                        available: item,
                        status: extensionManager.status(for: item.manifest),
                        onInstall: { install(item) },
                        onUpdate: { install(item) },
                        onDetails: {
                            detailRequest = ExtensionDetailRequest(
                                manifest: item.manifest,
                                repositoryID: item.repository.id,
                                repositoryName: item.repository.name,
                                duplicateRepositoryNames: item.duplicateRepositoryNames
                            )
                        }
                    )
                }
            }
        }
    }

    @ViewBuilder
    private var installedContent: some View {
        if extensionManager.installed.isEmpty {
            EmptyStateView(
                icon: "puzzlepiece.extension",
                title: "Nothing installed yet",
                message: "Install an extension from the Available tab and it shows up here. Installed extensions can be enabled, disabled, updated or uninstalled at any time."
            )
        } else {
            LazyVStack(spacing: 10) {
                ForEach(extensionManager.sortedInstalled) { item in
                    let update = extensionManager.latestAvailable(for: item.id, in: repoManager.repositories)
                    InstalledExtensionRow(
                        installed: item,
                        update: update,
                        onToggle: { enabled in
                            extensionManager.setEnabled(enabled, for: item.id)
                        },
                        onUpdate: {
                            if let update = update {
                                extensionManager.updateInstalled(item, using: update)
                                showBanner("Updated \(update.manifest.name) to v\(update.manifest.version).", error: false)
                            }
                        },
                        onUninstall: {
                            extensionManager.uninstall(item.id)
                            showBanner("Uninstalled \(item.manifest.name).", error: false)
                        },
                        onDetails: {
                            detailRequest = ExtensionDetailRequest(
                                manifest: update?.manifest ?? item.manifest,
                                repositoryID: update?.repository.id ?? item.repositoryID,
                                repositoryName: update?.repository.name ?? item.repositoryName,
                                duplicateRepositoryNames: []
                            )
                        }
                    )
                }
            }
        }
    }

    @ViewBuilder
    private var repositoriesContent: some View {
        if repoManager.repositories.isEmpty {
            EmptyStateView(
                icon: "externaldrive",
                title: "No repositories",
                message: "Repositories are JSON manifests you host yourself — a repository.json listing inline extensions and/or manifest URLs. Add the sample repository to see the format in action.",
                actionTitle: "Add Sample Repository",
                action: { addSampleRepository() }
            )
            Button {
                addMangayomiAnimeCatalogue()
            } label: {
                HStack(spacing: 7) {
                    Image(systemName: "film.stack")
                    Text("Add Mangayomi Anime Catalogue")
                }
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Color.vLilac)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }
            .buttonStyle(.plain)
            .disabled(isRefreshing)
            Button {
                addMangayomiMangaCatalogue()
            } label: {
                HStack(spacing: 7) {
                    Image(systemName: "book.closed.fill")
                    Text("Add Mangayomi Manga & Anime Catalogue")
                }
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Color.vLilac)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }
            .buttonStyle(.plain)
            .disabled(isRefreshing)
        } else {
            LazyVStack(spacing: 10) {
                ForEach(repoManager.repositories) { repository in
                    RepositoryRow(
                        repository: repository,
                        isRefreshing: refreshingRepositoryIDs.contains(repository.id),
                        onToggle: { enabled in
                            repoManager.setEnabled(enabled, for: repository.id)
                            showBanner(enabled ? "Enabled \(repository.name)." : "Disabled \(repository.name).", error: false)
                        },
                        onRefresh: { refresh(repository) },
                        onRemove: { pendingRemoval = repository }
                    )
                }
            }

            if !repoManager.repositories.contains(where: { $0.urlString == ExtensionRepositoryManager.sampleRepositoryURL }) {
                Button {
                    addSampleRepository()
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "sparkles")
                        Text("Add Veyra Sample Repository")
                    }
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color.vLilac)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }
                .buttonStyle(.plain)
            }

            if !repoManager.repositories.contains(where: { $0.urlString == ExtensionRepositoryManager.mangayomiAnimeCatalogueURL }) {
                Button {
                    addMangayomiAnimeCatalogue()
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "film.stack")
                        Text("Add Mangayomi Anime Catalogue")
                    }
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color.vLilac)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }
                .buttonStyle(.plain)
                .disabled(isRefreshing)
            }

            if !repoManager.repositories.contains(where: { $0.urlString == ExtensionRepositoryManager.mangayomiMangaCatalogueURL }) {
                Button {
                    addMangayomiMangaCatalogue()
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "book.closed.fill")
                        Text("Add Mangayomi Manga & Anime Catalogue")
                    }
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color.vLilac)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }
                .buttonStyle(.plain)
                .disabled(isRefreshing)
            }
        }
    }

    private var footnote: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(Color.vLilac)
                .padding(.top, 1)
            Text("Manifests are validated before they are listed (https repository URLs, safe ids, numeric versions, GET/POST endpoint templates). Installed extensions are stored as declarative data — no scripts, binaries or Swift code are downloaded or run.")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color.vTextTertiary)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 4)
    }

    // MARK: Actions

    private func showBanner(_ text: String, error: Bool) {
        bannerIsError = error
        bannerText = text
    }

    private func install(_ item: AvailableExtension) {
        let wasInstalled = extensionManager.installedExtension(for: item.manifest.id) != nil
        extensionManager.install(item.manifest, repository: item.repository)
        if wasInstalled {
            showBanner("Updated \(item.manifest.name) to v\(item.manifest.version).", error: false)
        } else {
            showBanner("Installed \(item.manifest.name) v\(item.manifest.version).", error: false)
        }
    }

    private func addMangayomiAnimeCatalogue() {
        guard !isRefreshing else { return }
        isRefreshing = true
        bannerText = nil
        Task {
            do {
                let repository = try await repoManager.addRepository(urlString: ExtensionRepositoryManager.mangayomiAnimeCatalogueURL)
                isRefreshing = false
                tab = .repositories
                showBanner("Added \(repository.name) as a catalogue-only repository. Its scripts are not installable in Veyra.", error: false)
            } catch {
                isRefreshing = false
                showBanner(error.localizedDescription, error: true)
            }
        }
    }

    private func addMangayomiMangaCatalogue() {
        guard !isRefreshing else { return }
        isRefreshing = true
        bannerText = nil
        Task {
            do {
                let repository = try await repoManager.addRepository(urlString: ExtensionRepositoryManager.mangayomiMangaCatalogueURL)
                isRefreshing = false
                tab = .repositories
                showBanner("Added \(repository.name) as a catalogue-only repository. Its scripts are not installable in Veyra.", error: false)
            } catch {
                isRefreshing = false
                showBanner(error.localizedDescription, error: true)
            }
        }
    }

    private func addSampleRepository() {
        guard !isRefreshing else { return }
        isRefreshing = true
        bannerText = nil
        Task {
            do {
                let repository = try await repoManager.addRepository(urlString: ExtensionRepositoryManager.sampleRepositoryURL)
                isRefreshing = false
                tab = .available
                let suffix = repository.extensions.count == 1 ? "1 extension" : "\(repository.extensions.count) extensions"
                showBanner("Added \(repository.name) with \(suffix).", error: false)
            } catch {
                isRefreshing = false
                showBanner(error.localizedDescription, error: true)
            }
        }
    }

    private func refresh(_ repository: ExtensionRepository) {
        guard !refreshingRepositoryIDs.contains(repository.id) else { return }
        refreshingRepositoryIDs.insert(repository.id)
        bannerText = nil
        Task {
            do {
                let updated = try await repoManager.refresh(repository.id)
                refreshingRepositoryIDs.remove(repository.id)
                let suffix = updated.extensions.count == 1 ? "1 extension" : "\(updated.extensions.count) extensions"
                showBanner("Refreshed \(updated.name) — \(suffix).", error: false)
            } catch {
                refreshingRepositoryIDs.remove(repository.id)
                showBanner("\(repository.name): \(error.localizedDescription)", error: true)
            }
        }
    }

    private func refreshAll() {
        guard !isRefreshing else { return }
        isRefreshing = true
        bannerText = nil
        Task {
            let failures = await repoManager.refreshAll()
            isRefreshing = false
            if failures.isEmpty {
                showBanner("All repositories refreshed.", error: false)
            } else {
                showBanner("Some repositories couldn't be refreshed:\n" + failures.joined(separator: "\n"), error: true)
            }
        }
    }
}

// MARK: - Available row

private struct AvailableExtensionRow: View {
    let available: AvailableExtension
    let status: ExtensionInstallationStatus
    let onInstall: () -> Void
    let onUpdate: () -> Void
    let onDetails: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button(action: onDetails) {
                HStack(alignment: .top, spacing: 12) {
                    extensionIconView(available.manifest.displayIcon)

                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Text(available.manifest.name)
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(Color.vText)
                                .lineLimit(1)
                            versionPillView(available.manifest.version)
                        }
                        Text("\(available.manifest.displayCategory.title)  •  \(available.repository.name)")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color.vLilac)
                            .lineLimit(1)
                        if let description = available.manifest.description {
                            Text(description)
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(Color.vTextSecondary)
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        if !available.duplicateRepositoryNames.isEmpty {
                            Text("Also offered by \(available.duplicateRepositoryNames.joined(separator: ", "))")
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(Color.vGold)
                                .lineLimit(1)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            HStack(spacing: 8) {
                if status.isInstalled {
                    HStack(spacing: 5) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 10, weight: .bold))
                        Text("Installed")
                            .font(.system(size: 11.5, weight: .bold))
                    }
                    .foregroundStyle(Color.vSuccess)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(Color.vSuccess.opacity(0.12), in: Capsule())
                    .overlay(Capsule().strokeBorder(Color.vSuccess.opacity(0.3), lineWidth: 1))
                }

                switch status {
                case .notInstalled:
                    RowActionButton(title: "Install", icon: "arrow.down.circle.fill", prominent: true, action: onInstall)
                case .installed:
                    EmptyView()
                case .updateAvailable(let version):
                    RowActionButton(title: "Update to v\(version)", icon: "arrow.up.circle.fill", prominent: true, action: onUpdate)
                }

                Spacer(minLength: 0)

                Button(action: onDetails) {
                    HStack(spacing: 4) {
                        Text("Details")
                            .font(.system(size: 11.5, weight: .bold))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 9, weight: .bold))
                    }
                    .foregroundStyle(Color.vLavender)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 7)
                    .background(Color.vPurple.opacity(0.22), in: Capsule())
                    .overlay(Capsule().strokeBorder(Color.vStrokeStrong, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(12)
        .background(Color.vSurface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
        )
    }
}

// MARK: - Installed row

private struct InstalledExtensionRow: View {
    let installed: InstalledExtension
    let update: ExtensionUpdate?
    let onToggle: (Bool) -> Void
    let onUpdate: () -> Void
    let onUninstall: () -> Void
    let onDetails: () -> Void

    private var pendingUpdate: ExtensionUpdate? {
        guard let update = update,
              ExtensionVersion.isNewer(update.manifest.version, than: installed.manifest.version) else {
            return nil
        }
        return update
    }

    private var subtitle: String {
        let source = installed.repositoryName ?? "Removed repository"
        return "\(installed.manifest.displayCategory.title)  •  \(source)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button(action: onDetails) {
                HStack(alignment: .top, spacing: 12) {
                    extensionIconView(installed.manifest.displayIcon)

                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Text(installed.manifest.name)
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(Color.vText)
                                .lineLimit(1)
                            versionPillView(installed.manifest.version)
                            if let update = pendingUpdate {
                                versionPillView(update.manifest.version, tint: .vGold)
                            }
                        }
                        Text(subtitle)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color.vLilac)
                            .lineLimit(1)
                        if let description = installed.manifest.description {
                            Text(description)
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(Color.vTextSecondary)
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            HStack(spacing: 8) {
                Toggle("", isOn: Binding(get: { installed.isEnabled }, set: { onToggle($0) }))
                    .labelsHidden()
                    .tint(Color.vVeyra)
                Text(installed.isEnabled ? "Enabled" : "Disabled")
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundStyle(installed.isEnabled ? Color.vSuccess : Color.vTextTertiary)

                Spacer(minLength: 0)

                if let update = pendingUpdate {
                    RowActionButton(title: "Update to v\(update.manifest.version)", icon: "arrow.up.circle.fill", prominent: true, action: onUpdate)
                }
                RowActionButton(title: "Uninstall", icon: "trash", destructive: true, action: onUninstall)
            }
        }
        .padding(12)
        .background(Color.vSurface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
        )
    }
}

// MARK: - Repository row

private struct RepositoryRow: View {
    let repository: ExtensionRepository
    let isRefreshing: Bool
    let onToggle: (Bool) -> Void
    let onRefresh: () -> Void
    let onRemove: () -> Void

    private var metaText: String {
        let count = repository.extensions.count
        let suffix = repository.catalogueOnly == true
            ? "Catalogue only · not installable"
            : (count == 1 ? "1 extension" : "\(count) extensions")
        if let date = repository.lastRefreshedAt {
            return "\(suffix)  •  Updated \(date.formatted(date: .abbreviated, time: .shortened))"
        }
        return suffix
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                extensionIconView("externaldrive.fill")

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(repository.name)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Color.vText)
                            .lineLimit(1)
                        if repository.isEnabled {
                            Text("Active")
                                .font(.system(size: 9.5, weight: .heavy))
                                .foregroundStyle(Color.vSuccess)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.vSuccess.opacity(0.14), in: Capsule())
                        }
                    }
                    Text(repository.urlString)
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundStyle(Color.vTextTertiary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Text(metaText)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color.vLilac)
                        .lineLimit(1)
                    if let description = repository.description {
                        Text(description)
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(Color.vTextSecondary)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 0)
            }

            HStack(spacing: 8) {
                Toggle("", isOn: Binding(get: { repository.isEnabled }, set: { onToggle($0) }))
                    .labelsHidden()
                    .tint(Color.vVeyra)
                Text(repository.isEnabled ? "Enabled" : "Disabled")
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundStyle(repository.isEnabled ? Color.vSuccess : Color.vTextTertiary)

                Spacer(minLength: 0)

                if isRefreshing {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .tint(Color.vLilac)
                        .scaleEffect(0.8)
                        .frame(width: 30, height: 30)
                } else {
                    RowActionButton(title: "Refresh", icon: "arrow.clockwise", action: onRefresh)
                }
                RowActionButton(title: "Remove", icon: "trash", destructive: true, action: onRemove)
            }
        }
        .padding(12)
        .background(Color.vSurface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
        )
    }
}

// MARK: - Add repository sheet

private struct AddRepositorySheet: View {
    let onAdded: (_ name: String, _ extensionCount: Int) -> Void

    @EnvironmentObject private var repoManager: ExtensionRepositoryManager
    @Environment(\.dismiss) private var dismiss

    @State private var urlText = ""
    @State private var isAdding = false
    @State private var errorMessage: String?

    var body: some View {
        ZStack {
            VeyraBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(alignment: .top, spacing: 12) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Add Repository")
                                .font(.system(size: 22, weight: .black))
                                .foregroundStyle(Color.vText)
                            Text("Point Veyra at a repository.json hosted on GitHub or any HTTPS server")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Color.vTextTertiary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                        CircleIconButton(systemName: "xmark", size: 34) {
                            dismiss()
                        }
                        .accessibilityLabel("Close")
                        .disabled(isAdding)
                    }

                    GlowCard(padding: 16) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("REPOSITORY URL")
                                .font(.system(size: 10.5, weight: .heavy))
                                .kerning(1.1)
                                .foregroundStyle(Color.vTextTertiary)

                            TextField(
                                "",
                                text: $urlText,
                                prompt: Text("https://raw.githubusercontent.com/…/repository.json").foregroundColor(Color.vTextTertiary),
                                axis: .vertical
                            )
                            .lineLimit(2...4)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled(true)
                            .keyboardType(.URL)
                            .font(.system(size: 12.5, weight: .medium, design: .monospaced))
                            .foregroundStyle(Color.vText)
                            .padding(12)
                            .background {
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(Color.white.opacity(0.06))
                            }
                            .overlay {
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
                            }
                            .onChange(of: urlText) { _, _ in
                                errorMessage = nil
                            }
                            .disabled(isAdding)

                            Button {
                                urlText = ExtensionRepositoryManager.sampleRepositoryURL
                                errorMessage = nil
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "sparkles")
                                    Text("Use the Veyra sample repository")
                                }
                                .font(.system(size: 11.5, weight: .bold))
                                .foregroundStyle(Color.vLilac)
                            }
                            .buttonStyle(.plain)
                            .disabled(isAdding)

                            Text("The URL must be https:// (http:// is only allowed for localhost). Veyra downloads the JSON manifest, validates every extension and lists them under Available.")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Color.vTextTertiary)
                                .lineSpacing(2)
                                .fixedSize(horizontal: false, vertical: true)

                            if let errorMessage = errorMessage {
                                messageBannerView(errorMessage, error: true)
                            }

                            Button {
                                add()
                            } label: {
                                HStack(spacing: 8) {
                                    if isAdding {
                                        ProgressView()
                                            .progressViewStyle(.circular)
                                            .tint(.white)
                                            .scaleEffect(0.7)
                                    } else {
                                        Image(systemName: "plus")
                                    }
                                    Text(isAdding ? "Fetching Repository…" : "Add Repository")
                                }
                            }
                            .buttonStyle(PrimaryGlowButtonStyle())
                            .disabled(isAdding || urlText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                            .opacity((isAdding || urlText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) ? 0.5 : 1)

                            Button {
                                dismiss()
                            } label: {
                                Text("Cancel")
                            }
                            .buttonStyle(SecondaryButtonStyle())
                            .disabled(isAdding)
                        }
                    }
                }
                .padding(18)
                .padding(.bottom, 12)
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Color.vBackground)
        .preferredColorScheme(.dark)
    }

    private func add() {
        guard !isAdding else { return }
        isAdding = true
        errorMessage = nil
        let raw = urlText
        Task {
            do {
                let repository = try await repoManager.addRepository(urlString: raw)
                isAdding = false
                onAdded(repository.name, repository.extensions.count)
                dismiss()
            } catch {
                isAdding = false
                errorMessage = error.localizedDescription
            }
        }
    }
}

// MARK: - Extension detail sheet

private struct ExtensionDetailSheet: View {
    let request: ExtensionDetailRequest

    @EnvironmentObject private var repoManager: ExtensionRepositoryManager
    @EnvironmentObject private var extensionManager: ExtensionManager
    @Environment(\.dismiss) private var dismiss

    @State private var webURL: WebURL?
    @State private var selectedEndpoint: ExtensionEndpoint?
    @State private var message: String?
    @State private var messageIsError = false

    private var manifest: ExtensionManifest { request.manifest }
    private var installed: InstalledExtension? { extensionManager.installedExtension(for: manifest.id) }
    private var latest: ExtensionUpdate? { extensionManager.latestAvailable(for: manifest.id, in: repoManager.repositories) }

    private var installRepository: ExtensionRepository? {
        if let id = request.repositoryID, let repository = repoManager.repositories.first(where: { $0.id == id }) {
            return repository
        }
        return latest?.repository
    }

    private var pendingUpdate: ExtensionUpdate? {
        guard let installed = installed, let latest = latest,
              ExtensionVersion.isNewer(latest.manifest.version, than: installed.manifest.version) else {
            return nil
        }
        return latest
    }

    private var repositoryName: String {
        if let name = request.repositoryName, !name.isEmpty { return name }
        if let id = request.repositoryID, let repository = repoManager.repositories.first(where: { $0.id == id }) {
            return repository.name
        }
        return "Unknown repository"
    }

    var body: some View {
        ZStack {
            VeyraBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    metaCard

                    if let description = manifest.description {
                        GlowCard(padding: 16) {
                            VStack(alignment: .leading, spacing: 8) {
                                sectionLabel("DESCRIPTION")
                                Text(description)
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(Color.vTextSecondary)
                                    .lineSpacing(3)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }

                    if !request.duplicateRepositoryNames.isEmpty {
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(Color.vGold)
                                .padding(.top, 1)
                            Text("Duplicate extension: this id is also offered by \(request.duplicateRepositoryNames.joined(separator: ", ")). Veyra keeps the highest version in Available.")
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(Color.vTextSecondary)
                                .lineSpacing(2)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.vGold.opacity(0.10), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }

                    endpointsCard

                    if let message = message {
                        messageBannerView(message, error: messageIsError)
                    }

                    actionButtons
                    footnote
                }
                .padding(18)
                .padding(.bottom, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Color.vBackground)
        .preferredColorScheme(.dark)
        .sheet(item: $webURL) { item in
            SafariView(url: item.url)
                .ignoresSafeArea()
        }
        .sheet(item: $selectedEndpoint) { endpoint in
            ExtensionEndpointTestSheet(endpoint: endpoint)
        }
    }

    // MARK: Pieces

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            extensionIconView(manifest.displayIcon, size: 54)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(manifest.name)
                        .font(.system(size: 20, weight: .black))
                        .foregroundStyle(Color.vText)
                        .lineLimit(2)
                    versionPillView(manifest.version)
                }
                Text(manifest.id)
                    .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(Color.vTextTertiary)
                    .lineLimit(1)
                HStack(spacing: 5) {
                    Image(systemName: manifest.displayCategory.systemImage)
                        .font(.system(size: 9, weight: .bold))
                    Text(manifest.displayCategory.title)
                        .font(.system(size: 11, weight: .bold))
                }
                .foregroundStyle(Color.vLilac)
            }
            Spacer(minLength: 0)
            CircleIconButton(systemName: "xmark", size: 34) {
                dismiss()
            }
            .accessibilityLabel("Close")
        }
    }

    private var metaCard: some View {
        GlowCard(padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                sectionLabel("DETAILS")
                infoRow("Repository", repositoryName)
                if let author = manifest.author {
                    infoRow("Author", author)
                }
                infoRow("Category", manifest.displayCategory.title)
                if let installed = installed {
                    infoRow("Status", installed.isEnabled ? "Installed • Enabled" : "Installed • Disabled")
                } else {
                    infoRow("Status", "Not installed")
                }
                if let update = pendingUpdate {
                    infoRow("Update", "v\(update.manifest.version) available")
                }
                if let homepage = manifest.homepage, let url = URL(string: homepage) {
                    Button {
                        webURL = WebURL(url: url)
                    } label: {
                        HStack(spacing: 7) {
                            Image(systemName: "arrow.up.right.square")
                            Text(homepage)
                                .lineLimit(1)
                                .truncationMode(.middle)
                        }
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundStyle(Color.vLilac)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    @ViewBuilder
    private var endpointsCard: some View {
        let endpoints = manifest.endpoints ?? []
        GlowCard(padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                sectionLabel("DECLARED API ENDPOINTS")
                if endpoints.isEmpty {
                    Text("This manifest doesn't declare any API endpoints.")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.vTextTertiary)
                } else {
                    ForEach(Array(endpoints.enumerated()), id: \.offset) { _, endpoint in
                        endpointRow(endpoint)
                    }
                    Text("Endpoints are listed from the manifest as declarative metadata; Veyra does not call them automatically.")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(Color.vTextTertiary)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private func endpointRow(_ endpoint: ExtensionEndpoint) -> some View {
        let methodTint: Color = endpoint.method == "GET" ? .vSuccess : .vGold
        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Text(endpoint.method)
                    .font(.system(size: 9, weight: .heavy, design: .monospaced))
                    .foregroundStyle(methodTint)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(methodTint.opacity(0.14), in: Capsule())
                    .overlay(Capsule().strokeBorder(methodTint.opacity(0.3), lineWidth: 1))
                Text(endpoint.name)
                    .font(.system(size: 12.5, weight: .bold))
                    .foregroundStyle(Color.vText)
                    .lineLimit(1)
            }
            Text(endpoint.urlTemplate)
                .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                .foregroundStyle(Color.vLilac)
                .fixedSize(horizontal: false, vertical: true)
            if let description = endpoint.description {
                Text(description)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color.vTextTertiary)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Button {
                selectedEndpoint = endpoint
            } label: {
                Label("Test endpoint", systemImage: "play.circle")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Color.vLilac)
            }
            .buttonStyle(.plain)
            .padding(.top, 3)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
        )
    }

    @ViewBuilder
    private var actionButtons: some View {
        if let installed = installed {
            Toggle(isOn: Binding(
                get: { extensionManager.installedExtension(for: manifest.id)?.isEnabled ?? installed.isEnabled },
                set: { enabled in
                    extensionManager.setEnabled(enabled, for: manifest.id)
                }
            )) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Extension enabled")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Color.vText)
                    Text("Disabled extensions stay installed but are marked inactive.")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Color.vTextSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .tint(Color.vVeyra)
            .padding(14)
            .background(Color.vSurface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
            )

            if let update = pendingUpdate {
                Button {
                    extensionManager.updateInstalled(installed, using: update)
                    messageIsError = false
                    message = "Updated \(update.manifest.name) to v\(update.manifest.version)."
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.up.circle.fill")
                        Text("Update to v\(update.manifest.version)")
                    }
                }
                .buttonStyle(PrimaryGlowButtonStyle())
            }

            Button(role: .destructive) {
                extensionManager.uninstall(manifest.id)
                messageIsError = false
                message = "Uninstalled \(manifest.name)."
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "trash")
                    Text("Uninstall Extension")
                }
            }
            .buttonStyle(DangerButtonStyle())
        } else {
            Button {
                guard let repository = installRepository else {
                    messageIsError = true
                    message = "This extension isn't offered by an enabled repository anymore. Refresh or re-enable its repository first."
                    return
                }
                extensionManager.install(manifest, repository: repository)
                messageIsError = false
                message = "Installed \(manifest.name) v\(manifest.version)."
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.down.circle.fill")
                    Text("Install Extension")
                }
            }
            .buttonStyle(PrimaryGlowButtonStyle())
        }
    }

    private var footnote: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(Color.vLilac)
                .padding(.top, 1)
            Text("Extensions are declarative JSON manifests. Veyra stores the manifest and its endpoint definitions; it does not execute downloaded code.")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color.vTextTertiary)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 4)
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 10.5, weight: .heavy))
            .kerning(1.2)
            .foregroundStyle(Color.vTextTertiary)
    }

    private func infoRow(_ label: String, _ value: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(label)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color.vTextSecondary)
            Spacer(minLength: 8)
            Text(value)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Color.vText)
                .multilineTextAlignment(.trailing)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}


// MARK: - Declarative endpoint test harness

private struct ExtensionEndpointTestSheet: View {
    let endpoint: ExtensionEndpoint

    @Environment(\.dismiss) private var dismiss
    @State private var parameters: [String: String] = [:]
    @State private var isRunning = false
    @State private var output: String?
    @State private var failed = false

    private var parameterNames: [String] {
        let pattern = #"\{([A-Za-z0-9_]+)\}"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let range = NSRange(endpoint.urlTemplate.startIndex..<endpoint.urlTemplate.endIndex, in: endpoint.urlTemplate)
        var seen = Set<String>()
        return regex.matches(in: endpoint.urlTemplate, range: range).compactMap { match in
            guard let range = Range(match.range(at: 1), in: endpoint.urlTemplate) else { return nil }
            let name = String(endpoint.urlTemplate[range])
            return seen.insert(name).inserted ? name : nil
        }
    }

    var body: some View {
        ZStack {
            VeyraBackground()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Endpoint test")
                                .font(.system(size: 22, weight: .black))
                                .foregroundStyle(Color.vText)
                            Text(endpoint.name)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Color.vLilac)
                        }
                        Spacer()
                        CircleIconButton(systemName: "xmark", size: 34) { dismiss() }
                    }

                    GlowCard(padding: 14) {
                        VStack(alignment: .leading, spacing: 7) {
                            Text(endpoint.method)
                                .font(.system(size: 10, weight: .heavy, design: .monospaced))
                                .foregroundStyle(Color.vSuccess)
                            Text(endpoint.urlTemplate)
                                .font(.system(size: 11, weight: .medium, design: .monospaced))
                                .foregroundStyle(Color.vTextSecondary)
                                .textSelection(.enabled)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    if parameterNames.isEmpty {
                        Text("This endpoint has no URL parameters.")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color.vTextSecondary)
                    } else {
                        GlowCard(padding: 14) {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("REQUEST PARAMETERS")
                                    .font(.system(size: 10, weight: .heavy))
                                    .foregroundStyle(Color.vTextTertiary)
                                ForEach(parameterNames, id: \.self) { name in
                                    VStack(alignment: .leading, spacing: 5) {
                                        Text(name)
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundStyle(Color.vTextSecondary)
                                        TextField("Enter \(name)", text: Binding(
                                            get: { parameters[name, default: ""] },
                                            set: { parameters[name] = $0 }
                                        ))
                                        .font(.system(size: 13, weight: .medium))
                                        .padding(11)
                                        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))
                                    }
                                }
                            }
                        }
                    }

                    Button {
                        Task { await runEndpoint() }
                    } label: {
                        HStack(spacing: 8) {
                            if isRunning { ProgressView().tint(.white) }
                            Text(isRunning ? "Running…" : "Run endpoint")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(PrimaryGlowButtonStyle())
                    .disabled(isRunning || parameterNames.contains(where: { (parameters[$0] ?? "").isEmpty }))

                    if let output {
                        GlowCard(padding: 14) {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(failed ? "REQUEST FAILED" : "RESPONSE")
                                    .font(.system(size: 10, weight: .heavy))
                                    .foregroundStyle(failed ? Color.vDanger : Color.vSuccess)
                                Text(output)
                                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                                    .foregroundStyle(Color.vTextSecondary)
                                    .textSelection(.enabled)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                    }

                    Text("Tests call the declared HTTP endpoint directly. Downloaded scripts are not executed.")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(Color.vTextTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(18)
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Color.vBackground)
        .preferredColorScheme(.dark)
    }

    @MainActor
    private func runEndpoint() async {
        isRunning = true
        output = nil
        defer { isRunning = false }
        do {
            let result = try await ExtensionRuntimeService.shared.execute(endpoint, parameters: parameters)
            output = String(result.prefix(16000))
            failed = false
        } catch {
            output = error.localizedDescription
            failed = true
        }
    }
}
