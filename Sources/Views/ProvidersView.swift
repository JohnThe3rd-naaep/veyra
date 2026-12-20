import SwiftUI
import UniformTypeIdentifiers

// MARK: - Draft

struct ProviderDraft: Identifiable {
    let id: UUID
    var name: String
    var baseURL: String
    var searchTemplate: String
    var systemImage: String
    var isNew: Bool

    static func new() -> ProviderDraft {
        ProviderDraft(
            id: UUID(),
            name: "",
            baseURL: "",
            searchTemplate: "",
            systemImage: ProviderStore.defaultIcon,
            isNew: true
        )
    }

    init(id: UUID, name: String, baseURL: String, searchTemplate: String, systemImage: String, isNew: Bool) {
        self.id = id
        self.name = name
        self.baseURL = baseURL
        self.searchTemplate = searchTemplate
        self.systemImage = systemImage
        self.isNew = isNew
    }

    init(provider: LegalProvider) {
        self.id = provider.id
        self.name = provider.name
        self.baseURL = provider.baseURL
        self.searchTemplate = provider.searchTemplate
        self.systemImage = provider.systemImage
        self.isNew = false
    }
}

// MARK: - Manage providers sheet

struct ProvidersSheet: View {
    @EnvironmentObject private var providers: ProviderStore
    @Environment(\.dismiss) private var dismiss

    @State private var draft: ProviderDraft?
    @State private var showImporter = false
    @State private var bannerText: String?
    @State private var bannerIsError = false

    var body: some View {
        ZStack {
            VioletBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    infoCard
                    actionButtons

                    if let bannerText = bannerText {
                        banner(bannerText, error: bannerIsError)
                    }

                    if providers.providers.isEmpty {
                        EmptyStateView(
                            icon: "square.stack.3d.up.fill",
                            title: "No providers yet",
                            message: "Add a legal streaming site as a search shortcut, or import a providers.json pack. Tapping a provider on an anime page opens that site's search results in Violet's browser.",
                            actionTitle: "Add Provider",
                            action: { draft = ProviderDraft.new() }
                        )
                    } else {
                        providerList
                        restoreButton
                    }

                    footnote
                }
                .padding(18)
                .padding(.bottom, 16)
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Color.vBackground)
        .preferredColorScheme(.dark)
        .sheet(item: $draft) { draft in
            ProviderEditorSheet(draft: draft)
        }
        .fileImporter(
            isPresented: $showImporter,
            allowedContentTypes: [.json],
            allowsMultipleSelection: false
        ) { result in
            handleImport(result)
        }
    }

    // MARK: Header & info

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Legal Providers")
                    .font(.system(size: 24, weight: .black, design: .rounded))
                    .foregroundStyle(Color.vText)
                Text("Search shortcuts for sites you already use")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(Color.vTextTertiary)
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
                            .violetGlow(radius: 10, opacity: 0.5)
                        Image(systemName: "square.stack.3d.up.fill")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.white)
                    }
                    Text("What is a provider?")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.vText)
                }

                Text("A provider is just a search URL template, for example https://www.crunchyroll.com/search?q={title}. On any anime page, Violet shows a Find on … shortcut that opens the provider's search for that title in the in-app browser.")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(Color.vTextSecondary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)

                Text("Providers are plain data: no scripts, no scraping, no stream extraction. Packs are JSON files you can import or export.")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.vTextSecondary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: Actions

    private var actionButtons: some View {
        VStack(spacing: 10) {
            Button {
                draft = ProviderDraft.new()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "plus")
                    Text("Add Provider")
                }
            }
            .buttonStyle(PrimaryGlowButtonStyle())

            HStack(spacing: 10) {
                Button {
                    showImporter = true
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "square.and.arrow.down")
                        Text("Import JSON")
                    }
                }
                .buttonStyle(SecondaryButtonStyle())

                if let exportURL = providers.exportFileURL {
                    ShareLink(item: exportURL) {
                        HStack(spacing: 7) {
                            Image(systemName: "square.and.arrow.up")
                            Text("Export JSON")
                        }
                    }
                    .buttonStyle(SecondaryButtonStyle())
                }
            }
        }
    }

    private func banner(_ text: String, error: Bool) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: error ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(error ? Color.vDanger : Color.vSuccess)
                .padding(.top, 1)
            Text(text)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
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

    // MARK: List

    private var providerList: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("\(providers.providers.count) PROVIDER\(providers.providers.count == 1 ? "" : "S")")
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .kerning(1.2)
                .foregroundStyle(Color.vTextTertiary)
                .padding(.horizontal, 2)

            LazyVStack(spacing: 10) {
                ForEach(providers.providers) { provider in
                    providerRow(provider)
                }
            }
        }
    }

    private func providerRow(_ provider: LegalProvider) -> some View {
        HStack(alignment: .center, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.vPurple.opacity(0.22))
                    .frame(width: 38, height: 38)
                Image(systemName: provider.systemImage)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color.vLilac)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(provider.name)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.vText)
                    .lineLimit(1)
                Text(provider.displayHost)
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color.vLilac)
                    .lineLimit(1)
                Text(provider.searchTemplate)
                    .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(Color.vTextTertiary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer(minLength: 0)

            HStack(spacing: 6) {
                Button {
                    draft = ProviderDraft(provider: provider)
                } label: {
                    Image(systemName: "pencil")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color.vLavender)
                        .frame(width: 32, height: 32)
                        .background(Color.vPurple.opacity(0.22), in: Circle())
                        .overlay(Circle().strokeBorder(Color.vStrokeStrong, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Edit \(provider.name)")

                Button {
                    providers.delete(provider.id)
                    bannerIsError = false
                    bannerText = "Removed \(provider.name)."
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.vDanger)
                        .frame(width: 32, height: 32)
                        .background(Color.vDanger.opacity(0.12), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Delete \(provider.name)")
            }
        }
        .padding(12)
        .background(VGradient.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.vStroke, lineWidth: 1)
        )
    }

    private var restoreButton: some View {
        Button {
            let added = providers.restoreDefaults()
            bannerIsError = false
            if added > 0 {
                bannerText = "Restored \(added) default provider\(added == 1 ? "" : "s")."
            } else {
                bannerText = "All default providers are already in your list."
            }
        } label: {
            HStack(spacing: 7) {
                Image(systemName: "arrow.counterclockwise")
                Text("Restore Default Providers")
            }
            .font(.system(size: 12, weight: .bold, design: .rounded))
            .foregroundStyle(Color.vLilac)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }
        .buttonStyle(.plain)
    }

    private var footnote: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(Color.vLilac)
                .padding(.top, 1)
            Text("Provider packs are plain JSON — URL templates only. Violet never loads scripts, binaries, or extension code, and providers only open pages in the in-app browser.")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color.vTextTertiary)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 4)
    }

    // MARK: Import

    private func handleImport(_ result: Result<[URL], Error>) {
        switch result {
        case .failure(let error):
            bannerIsError = true
            bannerText = error.localizedDescription
        case .success(let urls):
            guard let url = urls.first else { return }
            let didAccess = url.startAccessingSecurityScopedResource()
            defer {
                if didAccess {
                    url.stopAccessingSecurityScopedResource()
                }
            }
            do {
                let data = try Data(contentsOf: url)
                let summary = try providers.importProviders(from: data)
                bannerIsError = summary.added == 0
                bannerText = importText(summary)
            } catch {
                bannerIsError = true
                bannerText = error.localizedDescription
            }
        }
    }

    private func importText(_ summary: ProviderImportSummary) -> String {
        var lines: [String] = []
        if summary.added > 0 {
            lines.append("Imported \(summary.added) provider\(summary.added == 1 ? "" : "s").")
        } else {
            lines.append("No new providers were imported.")
        }
        if summary.skipped > 0 {
            lines.append("Skipped \(summary.skipped).")
        }
        lines.append(contentsOf: summary.problems.prefix(5))
        return lines.joined(separator: "\n")
    }
}

// MARK: - Editor sheet

struct ProviderEditorSheet: View {
    let draft: ProviderDraft

    @EnvironmentObject private var providers: ProviderStore
    @Environment(\.dismiss) private var dismiss

    @State private var name: String
    @State private var baseURL: String
    @State private var searchTemplate: String
    @State private var systemImage: String
    @State private var errorMessage: String?

    init(draft: ProviderDraft) {
        self.draft = draft
        _name = State(initialValue: draft.name)
        _baseURL = State(initialValue: draft.baseURL)
        _searchTemplate = State(initialValue: draft.searchTemplate)
        _systemImage = State(initialValue: draft.systemImage)
    }

    private var trimmedTemplate: String {
        searchTemplate.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var previewURL: URL? {
        let template = trimmedTemplate
        guard !template.isEmpty else { return nil }
        let encoded = "Frieren".addingPercentEncoding(withAllowedCharacters: ProviderStore.queryAllowed) ?? "Frieren"
        let filled = template.replacingOccurrences(of: "{title}", with: encoded)
        guard let url = URL(string: filled),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              let host = url.host, !host.isEmpty else { return nil }
        return url
    }

    var body: some View {
        ZStack {
            VioletBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    formCard
                    previewCard

                    if let errorMessage = errorMessage {
                        errorBanner(errorMessage)
                    }

                    saveButton
                    cancelButton

                    if !draft.isNew {
                        Button(role: .destructive) {
                            providers.delete(draft.id)
                            dismiss()
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "trash")
                                Text("Delete Provider")
                            }
                        }
                        .buttonStyle(DangerButtonStyle())
                    }

                    footnote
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

    // MARK: Pieces

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(draft.isNew ? "Add Provider" : "Edit Provider")
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundStyle(Color.vText)
                Text("A name, a base URL, and a search URL template")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.vTextTertiary)
            }
            Spacer(minLength: 0)
            CircleIconButton(systemName: "xmark", size: 34) {
                dismiss()
            }
            .accessibilityLabel("Close")
        }
    }

    private var formCard: some View {
        GlowCard(padding: 16) {
            VStack(alignment: .leading, spacing: 14) {
                fieldLabel("NAME")
                TextField("", text: $name, prompt: Text("Crunchyroll").foregroundColor(Color.vTextTertiary))
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled(true)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(Color.vText)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 11)
                    .background { inputBackground }
                    .overlay { inputStroke }

                fieldLabel("BASE URL")
                TextField("", text: $baseURL, prompt: Text("https://www.crunchyroll.com").foregroundColor(Color.vTextTertiary))
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
                    .keyboardType(.URL)
                    .font(.system(size: 13, weight: .medium, design: .monospaced))
                    .foregroundStyle(Color.vText)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 11)
                    .background { inputBackground }
                    .overlay { inputStroke }

                fieldLabel("SEARCH URL TEMPLATE")
                TextField(
                    "",
                    text: $searchTemplate,
                    prompt: Text("https://www.crunchyroll.com/search?q={title}").foregroundColor(Color.vTextTertiary),
                    axis: .vertical
                )
                .lineLimit(2...4)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .keyboardType(.URL)
                .font(.system(size: 12.5, weight: .medium, design: .monospaced))
                .foregroundStyle(Color.vText)
                .padding(.horizontal, 12)
                .padding(.vertical, 11)
                .background { inputBackground }
                .overlay { inputStroke }

                Text("Use {title} where the anime's name should go — Violet percent-encodes the title for you. Only http:// and https:// addresses are accepted.")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color.vTextTertiary)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)

                fieldLabel("ICON")
                iconPicker
            }
        }
    }

    private func fieldLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 10.5, weight: .heavy, design: .rounded))
            .kerning(1.1)
            .foregroundStyle(Color.vTextTertiary)
    }

    private var inputBackground: some View {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .fill(Color.vBackgroundLift.opacity(0.8))
    }

    private var inputStroke: some View {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .strokeBorder(Color.vStrokeStrong, lineWidth: 1)
    }

    private var iconPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(ProviderStore.iconChoices, id: \.self) { icon in
                    let selected = icon == systemImage
                    Button {
                        systemImage = icon
                    } label: {
                        Image(systemName: icon)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(selected ? Color.white : Color.vLilac)
                            .frame(width: 40, height: 40)
                            .background {
                                if selected {
                                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                                        .fill(VGradient.accentHorizontal)
                                } else {
                                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                                        .fill(Color.vPurple.opacity(0.18))
                                }
                            }
                            .overlay(
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .strokeBorder(selected ? Color.white.opacity(0.25) : Color.vStroke, lineWidth: 1)
                            )
                            .shadow(color: selected ? Color.vPurple.opacity(0.5) : Color.clear, radius: 8, x: 0, y: 3)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Icon \(icon)")
                }
            }
            .padding(.vertical, 2)
        }
    }

    private var previewCard: some View {
        GlowCard(padding: 14) {
            VStack(alignment: .leading, spacing: 8) {
                fieldLabel("PREVIEW")

                if trimmedTemplate.isEmpty {
                    Text("Enter a search URL template to preview the link for “Frieren”.")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.vTextSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                } else if let url = previewURL {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Color.vSuccess)
                            .padding(.top, 1)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("“Frieren” opens")
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundStyle(Color.vText)
                            Text(url.absoluteString)
                                .font(.system(size: 11, weight: .medium, design: .monospaced))
                                .foregroundStyle(Color.vLilac)
                                .fixedSize(horizontal: false, vertical: true)
                            Text("in Violet's in-app browser.")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Color.vTextTertiary)
                        }
                    }
                } else {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Color.vGold)
                            .padding(.top, 1)
                        Text("This template doesn't make a valid http(s) link yet. Make sure it starts with https:// and includes {title}.")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color.vTextSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    private func errorBanner(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Color.vDanger)
                .padding(.top, 1)
            Text(text)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.vDanger)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.vDanger.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var saveButton: some View {
        Button {
            save()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "checkmark")
                Text(draft.isNew ? "Add Provider" : "Save Changes")
            }
        }
        .buttonStyle(PrimaryGlowButtonStyle())
    }

    private var cancelButton: some View {
        Button {
            dismiss()
        } label: {
            Text("Cancel")
        }
        .buttonStyle(SecondaryButtonStyle())
    }

    private var footnote: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "hand.raised.fill")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(Color.vLilac)
                .padding(.top, 1)
            Text("Providers are search shortcuts only. They open the site's own search page in Violet's browser — Violet doesn't scrape results or play streams from provider pages.")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color.vTextTertiary)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 4)
    }

    // MARK: Save

    private func save() {
        let result = providers.upsert(
            id: draft.id,
            name: name,
            baseURL: baseURL,
            searchTemplate: searchTemplate,
            systemImage: systemImage,
            isNew: draft.isNew
        )
        switch result {
        case .success:
            errorMessage = nil
            dismiss()
        case .failure(let error):
            errorMessage = error.errorDescription ?? "Couldn't save this provider."
        }
    }
}
