import SwiftUI

/// Full-screen launch / loading overlay with the Discord community card, credits and a dismiss button.
/// Shown over the tab bar when the app opens (toggle: Settings → Community → Show launch screen).
struct LaunchOverlayView: View {
    let onDismiss: () -> Void

    @AppStorage("discordInviteURL") private var discordInviteURL = ""
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var revealed = false
    @State private var pulse = false
    @State private var webURL: WebURL?
    @State private var hint: String?

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                VeyraBackground()
                Color.black.opacity(0.30).ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        Spacer(minLength: 6)
                        logoBlock

                        if revealed {
                            communityCard
                                .transition(.opacity.combined(with: .move(edge: .bottom)))
                            creditsBlock
                                .transition(.opacity)
                            actionsBlock
                                .transition(.opacity)
                        } else {
                            loadingBlock
                        }

                        Spacer(minLength: 6)
                    }
                    .padding(.horizontal, 22)
                    .padding(.vertical, 18)
                    .frame(maxWidth: .infinity, minHeight: proxy.size.height)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .ignoresSafeArea()
        .overlay(alignment: .topTrailing) {
            CircleIconButton(systemName: "xmark", size: 36) {
                onDismiss()
            }
            .accessibilityLabel("Dismiss launch screen")
            .padding(.top, 54)
            .padding(.trailing, 18)
        }
        .task {
            guard !revealed else { return }
            try? await Task.sleep(nanoseconds: 550_000_000)
            withAnimation(.spring(response: 0.55, dampingFraction: 0.86)) {
                revealed = true
            }
        }
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
        .sheet(item: $webURL) { item in
            SafariView(url: item.url)
                .ignoresSafeArea()
        }
    }

    // MARK: - Logo

    private var logoBlock: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.vPurple.opacity(0.58), Color.clear],
                            center: .center,
                            startRadius: 6,
                            endRadius: 96
                        )
                    )
                    .frame(width: 190, height: 190)
                    .scaleEffect(reduceMotion ? 1.0 : (pulse ? 1.08 : 0.94))
                    .opacity(reduceMotion ? 0.8 : (pulse ? 0.92 : 0.6))

                VeyraGlyph(size: 98)
                    .scaleEffect(reduceMotion ? 1.0 : (pulse ? 1.03 : 0.98))
            }
            .frame(height: 152)

            Text("VEYRA")
                .font(.system(size: 36, weight: .black, design: .rounded))
                .kerning(6)
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color.white, Color.vLilac],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .shadow(color: Color.vPurple.opacity(0.6), radius: 18, x: 0, y: 6)

            Text("ANIME  ·  MOVIES  ·  SERIES")
                .font(.system(size: 10, weight: .heavy, design: .rounded))
                .kerning(2.4)
                .foregroundStyle(Color.vTextTertiary)
        }
    }

    private var loadingBlock: some View {
        VStack(spacing: 10) {
            ProgressView()
                .progressViewStyle(.circular)
                .tint(Color.vLilac)
            Text("Loading your library…")
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.vTextTertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 30)
    }

    // MARK: - Discord card

    private var communityCard: some View {
        GlowCard(padding: 18) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [Color(hex: 0x5865F2), Color(hex: 0x8B5CF6)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 46, height: 46)
                            .violetGlow(radius: 12, opacity: 0.55)
                        Image(systemName: "bubble.left.and.bubble.right.fill")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(.white)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text("Join our Discord server")
                            .font(.system(size: 18, weight: .black, design: .rounded))
                            .foregroundStyle(Color.vText)
                        Text("Updates, early builds, support and a place to chat with the community.")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(Color.vTextSecondary)
                            .lineSpacing(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }

                Button {
                    joinDiscord()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.up.right.circle.fill")
                        Text("Join Discord Server")
                    }
                }
                .buttonStyle(PrimaryGlowButtonStyle())

                if let hint = hint {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "info.circle.fill")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Color.vGold)
                            .padding(.top, 1)
                        Text(hint)
                            .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                            .foregroundStyle(Color.vTextSecondary)
                            .lineSpacing(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    // MARK: - Credits

    private var creditsBlock: some View {
        VStack(spacing: 10) {
            Text("CREDITS")
                .font(.system(size: 10.5, weight: .heavy, design: .rounded))
                .kerning(2.0)
                .foregroundStyle(Color.vTextTertiary)

            VStack(spacing: 8) {
                creditLine(icon: "paintbrush.fill", text: "Thank you to Kyuuuz for the design 💗")
                creditLine(icon: "heart.fill", text: "Thank you to JohnThe3rd 💗")
            }

            Text("For updates, join the Discord server.")
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(Color.vLilac)
                .padding(.top, 2)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .padding(.horizontal, 16)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(0.34), Color.white.opacity(0.05), Color.vPurple.opacity(0.32)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
    }

    private func creditLine(icon: String, text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(Color.vLilac)
            Text(text)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.vText)
                .multilineTextAlignment(.leading)
        }
    }

    // MARK: - Dismiss

    private var actionsBlock: some View {
        VStack(spacing: 10) {
            Button {
                onDismiss()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.right.circle.fill")
                    Text("Continue to Veyra")
                }
            }
            .buttonStyle(SecondaryButtonStyle())

            Text("You can turn this screen off in Settings → Community.")
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(Color.vTextTertiary)
                .multilineTextAlignment(.center)
        }
    }

    // MARK: - Discord action

    private func joinDiscord() {
        let trimmed = discordInviteURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmed),
              let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https",
              let host = url.host, !host.isEmpty else {
            hint = "The Discord invite isn't set yet. Add your server invite in Settings → Community, then tap Join again."
            return
        }
        hint = nil
        webURL = WebURL(url: url)
    }
}
