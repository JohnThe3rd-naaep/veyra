import SwiftUI
import UIKit

struct SettingsView: View {
    @EnvironmentObject private var library: LibraryStore
    @EnvironmentObject private var downloads: DownloadManager
    @EnvironmentObject private var providers: ProviderStore
    @EnvironmentObject private var extensionRepositories: ExtensionRepositoryManager
    @EnvironmentObject private var extensionManager: ExtensionManager
    @EnvironmentObject private var updateChecker: UpdateChecker
    @AppStorage("videoShaderID") private var videoShaderID = VideoColorShader.defaultID
    @AppStorage("videoShaderStrength") private var videoShaderStrength = 0.7
    @AppStorage("discordInviteURL") private var discordInviteURL = ""
    @AppStorage("showLaunchScreen") private var showLaunchScreen = true

    @State private var showProviders = false
    @State private var showExtensions = false
    @State private var confirmClearDownloads = false
    @State private var confirmResetProgress = false
    @State private var confirmClearLibrary = false
    @State private var webURL: WebURL?
    @State private var discordDraft = ""
    @State private var discordMessage: String?
    @State private var discordMessageIsError = false
    @State private var showLaunchPreview = false
    @State private var shaderPreview: UIImage?

    private var selectedShader: VideoColorShader {
        VideoColorShader.shader(withID: videoShaderID)
    }

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.1"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    var body: some View {
        NavigationStack {
            ZStack {
                VeyraBackground()

                ScrollView(showsIndicators: false) {
                    // LazyVStack keeps Settings light: cards are built only as they scroll into view.
                    LazyVStack(alignment: .leading, spacing: 14) {
                        topHeader
                        heroCard
                        videoShaderCard
                        providersCard
                        extensionsCard
                        communityCard
                        downloadsCard
                        libraryCard
                        sourcesCard
                        aboutCard
                        creditsCard
                        bottomSignature
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 8)
                    .padding(.bottom, 36)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .onAppear {
            discordDraft = discordInviteURL
            updateChecker.clearInfoMessage()
        }
        .fullScreenCover(isPresented: $showLaunchPreview) {
            LaunchOverlayView {
                showLaunchPreview = false
            }
        }
        .sheet(isPresented: $showProviders) {
            ProvidersSheet()
        }
        .sheet(isPresented: $showExtensions) {
            ExtensionsSheet()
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

    // MARK: - Header

    private var topHeader: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Settings")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(Color.vText)
                Text("Tune Veyra to your liking")
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(Color.vTextSecondary)
            }
            Spacer(minLength: 0)
            Text("v\(appVersion)")
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundStyle(Color.vTextSecondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.white.opacity(0.06), in: Capsule())
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.08), lineWidth: 1))
        }
    }

    // MARK: - Hero

    private var heroCard: some View {
        GlowCard(padding: 18) {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 14) {
                    VeyraGlyph(size: 56)

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Veyra")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(Color.vText)
                        Text("Anime library, providers and downloads.")
                            .font(.system(size: 12, weight: .regular))
                            .foregroundStyle(Color.vTextSecondary)
                            .lineSpacing(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }

                Divider().overlay(Color.white.opacity(0.06))

                HStack(spacing: 0) {
                    statTile(value: "\(library.entries.count)", label: "Titles")
                    statDivider
                    statTile(value: "\(downloads.items.count)", label: "Downloads")
                    statDivider
                    statTile(value: "\(providers.providers.count)", label: "Providers")
                    statDivider
                    statTile(value: "\(extensionManager.installed.count)", label: "Extensions")
                }
            }
        }
    }

    private func statTile(value: String, label: String) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.system(size: 19, weight: .bold))
                .foregroundStyle(Color.vText)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label)
                .font(.system(size: 11, weight: .regular))
                .foregroundStyle(Color.vTextSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
    }

    private var statDivider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.08))
            .frame(width: 1, height: 28)
    }

    // MARK: - Video colour shaders

    private var videoShaderCard: some View {
        settingsCard(title: "Video Colour Shader", icon: "camera.filters") {
            Text("A colour shader applied on top of playback to make anime look more vibrant. Pick a look and set its strength — colour grading runs on the GPU for every video you watch in Veyra.")
                .font(.system(size: 12.5, weight: .regular))
                .foregroundStyle(Color.vTextSecondary)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)

            shaderPreviewView

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(VideoColorShader.presets) { preset in
                        Button {
                            videoShaderID = preset.id
                        } label: {
                            Chip(title: preset.name, isSelected: videoShaderID == preset.id)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 2)
            }

            Text(selectedShader.subtitle)
                .font(.system(size: 11.5, weight: .regular))
                .foregroundStyle(Color.vTextSecondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack {
                Text("Strength")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.vTextSecondary)
                Spacer(minLength: 0)
                Text("\(Int((videoShaderStrength * 100).rounded()))%")
                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                    .foregroundStyle(Color.vLilac)
            }

            Slider(value: $videoShaderStrength, in: 0...1)
                .tint(Color.vPurple)
                .disabled(selectedShader.isOriginal)
                .opacity(selectedShader.isOriginal ? 0.4 : 1)

            Text("The same presets are available while watching — tap the colour button in the player to switch looks or adjust the strength on the fly.")
                .font(.system(size: 11, weight: .regular))
                .foregroundStyle(Color.vTextTertiary)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var shaderPreviewView: some View {
        ZStack(alignment: .bottomLeading) {
            if let shaderPreview = shaderPreview {
                Image(uiImage: shaderPreview)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity)
                    .frame(height: 150)
                    .clipped()
            } else {
                Color.white.opacity(0.05)
                    .frame(height: 150)
            }

            LinearGradient(
                colors: [Color.clear, Color.black.opacity(0.65)],
                startPoint: .center,
                endPoint: .bottom
            )

            HStack(spacing: 6) {
                Text(selectedShader.name)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.white)
                if !selectedShader.isOriginal {
                    Text("• \(Int((videoShaderStrength * 100).rounded()))%")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.vLavender)
                }
            }
            .padding(10)
        }
        .frame(height: 150)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
        )
        .task(id: "\(videoShaderID)|\(videoShaderStrength)") {
            // Debounce so dragging the slider doesn't render a preview on every tick;
            // results are cached per preset + strength inside VideoShaderProcessor.
            try? await Task.sleep(nanoseconds: 140_000_000)
            if Task.isCancelled { return }
            let shader = VideoColorShader.shader(withID: videoShaderID)
            let strength = videoShaderStrength
            shaderPreview = VideoShaderProcessor.previewImage(
                shader: shader,
                strength: strength,
                size: CGSize(width: 480, height: 225)
            )
        }
    }

    // MARK: - Providers

    private var providersCard: some View {
        settingsCard(title: "Providers", icon: "square.stack.3d.up.fill") {
            Text("Add website search shortcuts. On any anime page, Veyra shows a Find on … button that opens that site's search for the title in its in-app browser.")
                .font(.system(size: 12.5, weight: .regular))
                .foregroundStyle(Color.vTextSecondary)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)

            Text("\(providers.providers.count) provider\(providers.providers.count == 1 ? "" : "s")  •  JSON import / export  •  no code")
                .font(.system(size: 11.5, weight: .semibold))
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

    // MARK: - Extensions

    private var extensionsCard: some View {
        settingsCard(title: "Extensions", icon: "puzzlepiece.extension.fill") {
            Text("Add GitHub-hosted repositories of declarative provider packages. Browse what a repository offers, install or update extensions, enable or disable them, and remove repositories you no longer need.")
                .font(.system(size: 12.5, weight: .regular))
                .foregroundStyle(Color.vTextSecondary)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)

            Text("\(extensionRepositories.repositories.count) repositor\(extensionRepositories.repositories.count == 1 ? "y" : "ies")  •  \(extensionManager.installed.count) installed  •  no downloaded code")
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(Color.vLilac)

            Button {
                showExtensions = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "puzzlepiece.extension.fill")
                    Text("Manage Extensions")
                }
            }
            .buttonStyle(SecondaryButtonStyle())
        }
    }

    // MARK: - Community (Discord + launch screen)

    private var validDiscordInvite: URL? {
        let trimmed = discordInviteURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmed),
              let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https",
              let host = url.host, !host.isEmpty else { return nil }
        return url
    }

    private var communityCard: some View {
        settingsCard(title: "Community", icon: "bubble.left.and.bubble.right.fill") {
            Text("The launch screen's Join Discord Server button opens this invite link. Paste your server's invite (for example https://discord.gg/xxxxxx); it's stored only on this device.")
                .font(.system(size: 12.5, weight: .regular))
                .foregroundStyle(Color.vTextSecondary)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 6) {
                Image(systemName: validDiscordInvite == nil ? "circle" : "checkmark.circle.fill")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(validDiscordInvite == nil ? Color.vTextTertiary : Color.vSuccess)
                Text(validDiscordInvite == nil ? "No invite saved — the Join button shows a hint until you add one" : "Invite saved — the Join button opens it in Veyra's browser")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(validDiscordInvite == nil ? Color.vTextTertiary : Color.vTextSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            TextField(
                "",
                text: $discordDraft,
                prompt: Text(discordInviteURL.isEmpty ? "https://discord.gg/your-invite" : discordInviteURL)
                    .foregroundColor(Color.vTextTertiary)
            )
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled(true)
            .keyboardType(.URL)
            .font(.system(size: 12.5, weight: .medium, design: .monospaced))
            .foregroundStyle(Color.vText)
            .padding(.horizontal, 12)
            .padding(.vertical, 11)
            .background {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.white.opacity(0.06))
            }
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
            }
            .onChange(of: discordDraft) { _, _ in
                discordMessage = nil
            }

            if let discordMessage = discordMessage {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: discordMessageIsError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(discordMessageIsError ? Color.vDanger : Color.vSuccess)
                        .padding(.top, 1)
                    Text(discordMessage)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(discordMessageIsError ? Color.vDanger : Color.vText)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Button {
                saveDiscordInvite()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark")
                    Text("Save Invite")
                }
            }
            .buttonStyle(PrimaryGlowButtonStyle())

            if let url = validDiscordInvite {
                Button {
                    webURL = WebURL(url: url)
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.up.right.square")
                        Text("Open Discord Invite")
                    }
                }
                .buttonStyle(SecondaryButtonStyle())
            }

            Divider().overlay(Color.white.opacity(0.10))

            Toggle(isOn: $showLaunchScreen) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Show launch screen")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Color.vText)
                    Text("Shows the Veyra loading screen with the Discord button and credits when the app opens.")
                        .font(.system(size: 11, weight: .regular))
                        .foregroundStyle(Color.vTextSecondary)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .tint(Color.vVeyra)

            Button {
                showLaunchPreview = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "eye.fill")
                    Text("Preview Launch Screen")
                }
            }
            .buttonStyle(SecondaryButtonStyle())

            Button {
                if let url = URL(string: "https://x.com/naaepx") {
                    webURL = WebURL(url: url)
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.up.right.square")
                    Text("Follow @naaepx on X")
                }
            }
            .buttonStyle(SecondaryButtonStyle())
        }
    }

    private func saveDiscordInvite() {
        let trimmed = discordDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            discordInviteURL = ""
            discordDraft = ""
            discordMessageIsError = false
            discordMessage = "Invite cleared. The launch screen's Join button will show a hint until you add one."
            return
        }

        let candidate = trimmed.contains("://") ? trimmed : "https://" + trimmed
        guard let url = URL(string: candidate),
              let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https",
              let host = url.host, !host.isEmpty else {
            discordMessageIsError = true
            discordMessage = "That doesn't look like a valid link. Try something like https://discord.gg/xxxxxx."
            return
        }

        let lowerHost = host.lowercased()
        guard lowerHost.contains("discord.gg") || lowerHost.contains("discord.com") || lowerHost.contains("discordapp.com") else {
            discordMessageIsError = true
            discordMessage = "Use a Discord invite link (discord.gg/… or discord.com/invite/…)."
            return
        }

        discordInviteURL = url.absoluteString
        discordDraft = url.absoluteString
        discordMessageIsError = false
        discordMessage = "Saved. The launch screen's Join Discord Server button now opens this invite."
    }

    // MARK: - Downloads

    private var downloadsCard: some View {
        settingsCard(title: "Downloads", icon: "arrow.down.circle.fill") {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(ByteCountFormatter.string(fromByteCount: downloads.totalBytesOnDisk, countStyle: .file))
                        .font(.system(size: 19, weight: .bold))
                        .foregroundStyle(Color.vText)
                    Text("\(downloads.items.count) item\(downloads.items.count == 1 ? "" : "s")  •  \(downloads.activeCount) active")
                        .font(.system(size: 11, weight: .regular))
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
                .font(.system(size: 12.5, weight: .regular))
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

    // MARK: - Sources

    private var sourcesCard: some View {
        settingsCard(title: "Sources & Info", icon: "checkmark.seal.fill") {
            Text("Anime metadata, direct video links and site shortcuts — all in one library.")
                .font(.system(size: 12.5, weight: .regular))
                .foregroundStyle(Color.vTextSecondary)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)

            bulletRow(
                icon: "sparkles",
                title: "Anime metadata & artwork",
                text: "AniList's public GraphQL API. No account needed."
            )
            bulletRow(
                icon: "play.rectangle.fill",
                title: "Direct links",
                text: "Play or download direct MP4, MOV, M4V or HLS links — your own server or media files."
            )
            bulletRow(
                icon: "square.stack.3d.up.fill",
                title: "Providers",
                text: "Search shortcuts that open a site's search page in Veyra's in-app browser."
            )
        }
    }

    // MARK: - About

    private var aboutCard: some View {
        settingsCard(title: "About", icon: "info.circle.fill") {
            infoRow("Version", appVersion)
            infoRow("Bundle ID", Bundle.main.bundleIdentifier ?? "com.example.veyra")
            infoRow("Minimum iOS", "17.0")

            Button {
                Task { await updateChecker.checkForUpdates(manual: true) }
            } label: {
                HStack(spacing: 8) {
                    if updateChecker.isChecking {
                        ProgressView()
                            .progressViewStyle(.circular)
                            .tint(Color.vLavender)
                            .scaleEffect(0.7)
                    } else {
                        Image(systemName: "arrow.triangle.2.circlepath")
                    }
                    Text(updateChecker.isChecking ? "Checking for Updates…" : "Check for Updates")
                }
            }
            .buttonStyle(SecondaryButtonStyle())
            .disabled(updateChecker.isChecking)
            .opacity(updateChecker.isChecking ? 0.6 : 1)

            if let message = updateChecker.infoMessage {
                Text(message)
                    .font(.system(size: 11.5, weight: .regular))
                    .foregroundStyle(updateChecker.infoMessageIsError ? Color.vDanger : Color.vTextSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text("Veyra is built for sideloading. An unsigned IPA contains no Apple credentials — you sign it with your own developer account before installing.")
                .font(.system(size: 10.5, weight: .regular))
                .foregroundStyle(Color.vTextTertiary)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Credits

    private var creditsCard: some View {
        settingsCard(title: "Credits", icon: "heart.fill") {
            HStack(spacing: 12) {
                VeyraGlyph(size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Created by @JohnThe3rd-naaep")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color.vText)
                    Text("Design by Kyuuuz 💗  •  Thank you to JohnThe3rd 💗")
                        .font(.system(size: 11, weight: .regular))
                        .foregroundStyle(Color.vTextSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(10)
            .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.07), lineWidth: 1)
            )

            creditRow(icon: "paintbrush.fill", title: "Design", value: "Kyuuuz 💗")
            creditRow(icon: "sparkles", title: "Anime metadata & artwork", value: "AniList")
            creditRow(icon: "hammer.fill", title: "Built with", value: "SwiftUI · Core Image · AVKit · SafariServices")

            Text("Thank you to AniList for its public API. Updates are posted on X at @naaepx.")
                .font(.system(size: 10.5, weight: .regular))
                .foregroundStyle(Color.vTextTertiary)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)

            Button {
                if let url = URL(string: "https://github.com/JohnThe3rd-naaep") {
                    webURL = WebURL(url: url)
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "link")
                    Text("github.com/JohnThe3rd-naaep")
                }
            }
            .buttonStyle(SecondaryButtonStyle())

            HStack(spacing: 10) {
                Button {
                    if let url = URL(string: "https://anilist.co") {
                        webURL = WebURL(url: url)
                    }
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "arrow.up.right.square")
                        Text("anilist.co")
                    }
                }
                .buttonStyle(SecondaryButtonStyle())

                Button {
                    if let url = URL(string: "https://x.com/naaepx") {
                        webURL = WebURL(url: url)
                    }
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "arrow.up.right.square")
                        Text("@naaepx")
                    }
                }
                .buttonStyle(SecondaryButtonStyle())
            }
        }
    }

    private var bottomSignature: some View {
        VStack(spacing: 6) {
            VeyraGlyph(size: 28)
            Text("Veyra \(appVersion)")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color.vTextSecondary)
            Text("Created by @JohnThe3rd-naaep")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.vLilac)
            Text("Thank you to Kyuuuz for the design 💗")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color.vTextSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 10)
        .padding(.bottom, 6)
    }

    // MARK: - Helpers

    private func settingsCard<Content: View>(title: String, icon: String, @ViewBuilder content: () -> Content) -> some View {
        GlowCard(padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: icon)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.vLilac)
                        .frame(width: 16)
                    Text(title.uppercased())
                        .font(.system(size: 11, weight: .semibold))
                        .kerning(1.3)
                        .foregroundStyle(Color.vTextSecondary)
                    Spacer(minLength: 0)
                }
                content()
            }
        }
    }

    private func bulletRow(icon: String, title: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.vLilac)
                .frame(width: 26, height: 26)
                .background(Color.vPurple.opacity(0.20), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 12.5, weight: .bold))
                    .foregroundStyle(Color.vText)
                Text(text)
                    .font(.system(size: 11.5, weight: .regular))
                    .foregroundStyle(Color.vTextSecondary)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func creditRow(icon: String, title: String, value: String) -> some View {
        HStack(alignment: .center, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.vLilac)
                .frame(width: 26, height: 26)
                .background(Color.vPurple.opacity(0.20), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(Color.vTextTertiary)
                Text(value)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Color.vText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
    }

    private func infoRow(_ label: String, _ value: String) -> some View {
        HStack(spacing: 10) {
            Text(label)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color.vTextSecondary)
            Spacer(minLength: 0)
            Text(value)
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .foregroundStyle(Color.vText)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }
}
