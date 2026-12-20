import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var library: LibraryStore
    @EnvironmentObject private var downloads: DownloadManager
    @EnvironmentObject private var providers: ProviderStore

    @State private var showSupportedSites = false
    @State private var showProviders = false
    @State private var confirmClearDownloads = false
    @State private var confirmResetProgress = false
    @State private var confirmClearLibrary = false
    @State private var webURL: WebURL?

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    var body: some View {
        NavigationStack {
            ZStack {
                VioletBackground()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        ScreenHeader(title: "Settings", subtitle: "Violet \(appVersion)")

                        VStack(alignment: .leading, spacing: 16) {
                            downloadsCard
                            libraryCard
                            providersCard
                            legalCard
                            aboutCard
                        }
                        .padding(.horizontal, 18)
                    }
                    .padding(.bottom, 28)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .sheet(isPresented: $showSupportedSites) {
            SupportedSitesSheet()
        }
        .sheet(isPresented: $showProviders) {
            ProvidersSheet()
        }
        .sheet(item: $webURL) { item in
            SafariView(url: item.url)
                .ignoresSafeArea()
        }
        .confirmationDialog(
            "Delete all downloads?",
            isPresented: $confirmClearDownloads,
            titleVisibility: .visible
        ) {
            Button("Delete All Downloads", role: .destructive) { downloads.deleteAll() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Active downloads are cancelled and all saved video files are removed from this device.")
        }
        .confirmationDialog(
            "Reset watch progress?",
            isPresented: $confirmResetProgress,
            titleVisibility: .visible
        ) {
            Button("Reset Progress", role: .destructive) { library.resetProgress() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Your library stays, but every episode position is cleared.")
        }
        .confirmationDialog(
            "Clear library?",
            isPresented: $confirmClearLibrary,
            titleVisibility: .visible
        ) {
            Button("Clear Library & Progress", role: .destructive) { library.clearLibrary() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Removes every title and watch position from your library. Downloads are not affected.")
        }
    }

    // MARK: - Downloads

    private var downloadsCard: some View {
        settingsCard(title: "Downloads", icon: "arrow.down.circle.fill") {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(ByteCountFormatter.string(fromByteCount: downloads.totalBytesOnDisk, countStyle: .file))
                        .font(.system(size: 19, weight: .black, design: .rounded))
                        .foregroundStyle(Color.vText)
                    Text("\(downloads.items.count) item\(downloads.items.count == 1 ? "" : "s")  •  \(downloads.activeCount) active")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Color.vTextSecondary)
                }
                Spacer(minLength: 0)
            }

            Button(role: .destructive) {
                confirmClearDownloads = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "trash")
                    Text("Delete All Downloads")
                }
            }
            .buttonStyle(DangerButtonStyle())
            .disabled(downloads.items.isEmpty)
            .opacity(downloads.items.isEmpty ? 0.45 : 1)
        }
    }

    // MARK: - Library

    private var libraryCard: some View {
        settingsCard(title: "Library", icon: "rectangle.stack.fill") {
            Text("\(library.entries.count) title\(library.entries.count == 1 ? "" : "s") in your library  •  \(library.continueWatching.count) in progress")
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(Color.vTextSecondary)

            Button {
                confirmResetProgress = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.counterclockwise")
                    Text("Reset Watch Progress")
                }
            }
            .buttonStyle(SecondaryButtonStyle())
            .disabled(library.progress.isEmpty)
            .opacity(library.progress.isEmpty ? 0.45 : 1)

            Button(role: .destructive) {
                confirmClearLibrary = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "trash")
                    Text("Clear Library & Progress")
                }
            }
            .buttonStyle(DangerButtonStyle())
            .disabled(library.entries.isEmpty && library.progress.isEmpty)
            .opacity((library.entries.isEmpty && library.progress.isEmpty) ? 0.45 : 1)
        }
    }

    // MARK: - Legal providers

    private var providersCard: some View {
        settingsCard(title: "Legal Providers", icon: "square.stack.3d.up.fill") {
            Text("Add legal streaming sites as search shortcuts. On any anime page, Violet shows a Find on … button that opens that site's search for the title in its in-app browser.")
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(Color.vTextSecondary)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)

            Text("\(providers.providers.count) provider\(providers.providers.count == 1 ? "" : "s")  •  JSON import / export  •  no code")
                .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.vLilac)

            Button {
                showProviders = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "slider.horizontal.3")
                    Text("Manage Providers")
                }
            }
            .buttonStyle(SecondaryButtonStyle())
        }
    }

    // MARK: - Legal

    private var legalCard: some View {
        settingsCard(title: "Legal & Sources", icon: "checkmark.seal.fill") {
            Text("Violet is a front end for your own legal library. It doesn't host, scrape, or supply anime streams.")
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(Color.vTextSecondary)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)

            bulletRow(
                icon: "sparkles",
                title: "Metadata & artwork",
                text: "AniList's public GraphQL API. No account needed."
            )
            bulletRow(
                icon: "safari.fill",
                title: "Legal streaming sites",
                text: "Pasted links to supported services open in Violet's in-app browser, where you watch with your own account."
            )
            bulletRow(
                icon: "play.rectangle.fill",
                title: "Direct links",
                text: "Play or download direct MP4, MOV, M4V or HLS links you're allowed to use — your own server, public-domain or Creative Commons media."
            )

            Button {
                showSupportedSites = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "list.bullet")
                    Text("Supported Legal Sites")
                }
            }
            .buttonStyle(SecondaryButtonStyle())

            Button {
                if let url = URL(string: "https://anilist.co") {
                    webURL = WebURL(url: url)
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.up.right.square")
                    Text("anilist.co")
                }
            }
            .buttonStyle(SecondaryButtonStyle())
        }
    }

    // MARK: - About

    private var aboutCard: some View {
        settingsCard(title: "About", icon: "info.circle.fill") {
            infoRow("Version", appVersion)
            infoRow("Bundle ID", Bundle.main.bundleIdentifier ?? "com.example.violet")
            infoRow("Minimum iOS", "17.0")

            Text("Violet is built for sideloading. An unsigned IPA contains no Apple credentials — you sign it with your own developer account before installing.")
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(Color.vTextTertiary)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Helpers

    private func settingsCard<Content: View>(title: String, icon: String, @ViewBuilder content: () -> Content) -> some View {
        GlowCard(padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: icon)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color.vLilac)
                    Text(title.uppercased())
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .kerning(1.2)
                        .foregroundStyle(Color.vTextSecondary)
                }
                content()
            }
        }
    }

    private func bulletRow(icon: String, title: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(Color.vLilac)
                .frame(width: 26, height: 26)
                .background(Color.vPurple.opacity(0.2), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 12.5, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.vText)
                Text(text)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(Color.vTextSecondary)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func infoRow(_ label: String, _ value: String) -> some View {
        HStack(spacing: 10) {
            Text(label)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.vTextSecondary)
            Spacer(minLength: 0)
            Text(value)
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundStyle(Color.vText)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }
}

// MARK: - Supported sites sheet

struct SupportedSitesSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            VioletBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(alignment: .top, spacing: 12) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Supported Legal Sites")
                                .font(.system(size: 22, weight: .black, design: .rounded))
                                .foregroundStyle(Color.vText)
                            Text("Pasted links are recognised and opened in Violet's in-app browser.")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Color.vTextTertiary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                        CircleIconButton(systemName: "xmark", size: 34) {
                            dismiss()
                        }
                        .accessibilityLabel("Close")
                    }

                    VStack(spacing: 10) {
                        ForEach(LinkInspector.legalServices) { service in
                            HStack(spacing: 12) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(Color.vPurple.opacity(0.22))
                                        .frame(width: 38, height: 38)
                                    Image(systemName: service.systemImage)
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundStyle(Color.vLilac)
                                }

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(service.name)
                                        .font(.system(size: 14, weight: .bold, design: .rounded))
                                        .foregroundStyle(Color.vText)
                                    Text(service.domains.joined(separator: ", "))
                                        .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                                        .foregroundStyle(Color.vTextTertiary)
                                        .lineLimit(1)
                                    Text(service.tagline)
                                        .font(.system(size: 10.5, weight: .medium))
                                        .foregroundStyle(Color.vTextSecondary)
                                }

                                Spacer(minLength: 0)
                            }
                            .padding(12)
                            .background(VGradient.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .strokeBorder(Color.vStroke, lineWidth: 1)
                            )
                        }
                    }

                    Text("Using another legal service? Paste its link and Violet will still open the page in the in-app browser — only the sites above get a recognised badge.")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(Color.vTextTertiary)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(18)
                .padding(.bottom, 16)
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Color.vBackground)
        .preferredColorScheme(.dark)
    }
}
