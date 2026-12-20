import SwiftUI

// MARK: - Background

/// Calm, static near-black canvas with two faint violet light leaks.
struct VeyraBackground: View {
    var body: some View {
        ZStack {
            Color.vBackground
            RadialGradient(
                colors: [Color(hex: 0x3B2A8C).opacity(0.30), Color.clear],
                center: UnitPoint(x: 0.88, y: -0.04),
                startRadius: 20,
                endRadius: 430
            )
            RadialGradient(
                colors: [Color(hex: 0x231A4D).opacity(0.32), Color.clear],
                center: UnitPoint(x: 0.02, y: 0.84),
                startRadius: 20,
                endRadius: 400
            )
            LinearGradient(
                colors: [Color.clear, Color.black.opacity(0.20)],
                startPoint: .center,
                endPoint: .bottom
            )
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

// MARK: - Backdrop (banner with blurred poster fallback)

struct BackdropImage: View {
    let bannerURL: URL?
    let fallbackURL: URL?

    var body: some View {
        if let bannerURL = bannerURL {
            RemoteImage(url: bannerURL)
        } else if let fallbackURL = fallbackURL {
            ZStack {
                Color.vSurface
                // Cover fill for titles that don't have a wide banner on AniList.
                // The slight blur keeps it readable as artwork instead of a flat wash.
                RemoteImage(url: fallbackURL)
                    .blur(radius: 10)
                    .scaleEffect(1.18)
                    .opacity(0.92)
                LinearGradient(
                    colors: [Color.vBackground.opacity(0.10), Color.vBackground.opacity(0.62)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .clipped()
        } else {
            Color.vSurface
        }
    }
}

// MARK: - Remote image

struct RemoteImage: View {
    let url: URL?

    var body: some View {
        // The clear base view defines the layout size (from the parent's proposal) and the
        // image is drawn in an overlay, so scaledToFill can never push neighbouring content
        // around or inflate the card it sits in.
        Color.clear
            .overlay {
                AsyncImage(url: url, transaction: Transaction(animation: .easeInOut(duration: 0.25))) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                    case .failure:
                        placeholder
                    case .empty:
                        placeholder
                    @unknown default:
                        placeholder
                    }
                }
            }
            .clipped()
    }

    private var placeholder: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: 0x181622), Color(hex: 0x0D0C12)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Image(systemName: "sparkles.tv")
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(Color.white.opacity(0.18))
        }
    }
}

// MARK: - Poster art

struct PosterArt: View {
    let url: URL?
    var cornerRadius: CGFloat = 12

    var body: some View {
        Color.clear
            .aspectRatio(2.0 / 3.0, contentMode: .fit)
            .overlay {
                RemoteImage(url: url)
            }
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.07), lineWidth: 1)
            }
    }
}

struct PosterCard: View {
    let media: Media
    var width: CGFloat = 128

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            PosterArt(url: media.coverURL)
                .frame(width: width, height: width * 1.5)
                .overlay(alignment: .bottomLeading) {
                    if let score = media.scoreText {
                        HStack(spacing: 3) {
                            Image(systemName: "star.fill")
                                .font(.system(size: 8, weight: .bold))
                            Text(score)
                                .font(.system(size: 10, weight: .semibold))
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                        .background(Color.black.opacity(0.72), in: Capsule())
                        .padding(7)
                    }
                }

            Text(media.displayTitle)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color.vText)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .frame(width: width, alignment: .leading)

            Text(media.metaLine)
                .font(.system(size: 11, weight: .regular))
                .foregroundStyle(Color.vTextSecondary)
                .lineLimit(1)
                .frame(width: width, alignment: .leading)
        }
        .frame(width: width, alignment: .leading)
        .contentShape(Rectangle())
    }
}

struct PosterTile: View {
    let media: Media

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            PosterArt(url: media.coverURL)
                .overlay(alignment: .topTrailing) {
                    if let score = media.scoreText {
                        HStack(spacing: 3) {
                            Image(systemName: "star.fill")
                                .font(.system(size: 8, weight: .bold))
                            Text(score)
                                .font(.system(size: 9, weight: .semibold))
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(Color.black.opacity(0.72), in: Capsule())
                        .padding(6)
                    }
                }

            Text(media.displayTitle)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color.vText)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)

            Text(media.formatText)
                .font(.system(size: 11, weight: .regular))
                .foregroundStyle(Color.vTextSecondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}

// MARK: - Headers

struct ScreenHeader<Trailing: View>: View {
    let title: String
    let subtitle: String?
    let trailing: Trailing

    init(title: String, subtitle: String? = nil, @ViewBuilder trailing: () -> Trailing) {
        self.title = title
        self.subtitle = subtitle
        self.trailing = trailing()
    }

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(Color.vText)
                if let subtitle = subtitle {
                    Text(subtitle)
                        .font(.system(size: 13, weight: .regular))
                        .foregroundStyle(Color.vTextSecondary)
                        .lineLimit(2)
                }
            }
            Spacer(minLength: 0)
            trailing
        }
        .padding(.horizontal, 18)
        .padding(.top, 8)
    }
}

extension ScreenHeader where Trailing == EmptyView {
    init(title: String, subtitle: String? = nil) {
        self.init(title: title, subtitle: subtitle) {
            EmptyView()
        }
    }
}

struct SectionHeader: View {
    let title: String
    var subtitle: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(Color.vText)
            if let subtitle = subtitle {
                Text(subtitle)
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(Color.vTextSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 18)
    }
}

// MARK: - Brand

/// The Veyra "V" mark: a violet gradient V on a dark tile.
struct VeyraGlyph: View {
    var size: CGFloat = 36

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0x2B1F5E), Color(hex: 0x0D0B18)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            VMarkShape()
                .stroke(
                    LinearGradient(
                        colors: [Color(hex: 0xFFFFFF), Color(hex: 0xD9CCFF), Color(hex: 0x8B6DFF)],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    style: StrokeStyle(lineWidth: size * 0.13, lineCap: .round, lineJoin: .round)
                )
                .padding(size * 0.25)
                .shadow(color: Color.vPurple.opacity(0.5), radius: size * 0.12, x: 0, y: 0)

            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(0.42), Color.white.opacity(0.06)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: max(1, size * 0.025)
                )
        }
        .frame(width: size, height: size)
    }
}

struct VMarkShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        return path
    }
}

struct BrandMark: View {
    var body: some View {
        HStack(spacing: 9) {
            VeyraGlyph(size: 32)
            VStack(alignment: .leading, spacing: 1) {
                Text("VEYRA")
                    .font(.system(size: 19, weight: .heavy))
                    .kerning(4)
                    .foregroundStyle(Color.vText)
                Text("STREAM LIBRARY")
                    .font(.system(size: 7, weight: .bold))
                    .kerning(2.4)
                    .foregroundStyle(Color.vTextTertiary)
            }
        }
    }
}

// MARK: - Controls

struct CircleIconButton: View {
    let systemName: String
    var size: CGFloat = 38
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: size * 0.38, weight: .semibold))
                .foregroundStyle(Color.vText)
                .frame(width: size, height: size)
                .background(Color.black.opacity(0.45), in: Circle())
                .overlay(Circle().strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

struct Chip: View {
    let title: String
    var isSelected: Bool = false
    var icon: String? = nil

    var body: some View {
        HStack(spacing: 6) {
            if let icon = icon {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .semibold))
            }
            Text(title)
                .font(.system(size: 13, weight: .semibold))
        }
        .foregroundStyle(isSelected ? Color.white : Color.vTextSecondary)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background {
            if isSelected {
                Capsule().fill(Color.vPurple)
            } else {
                Capsule().fill(Color.white.opacity(0.06))
            }
        }
        .overlay(
            Capsule().strokeBorder(
                isSelected ? Color.white.opacity(0.14) : Color.white.opacity(0.08),
                lineWidth: 1
            )
        )
    }
}

// MARK: - Card surface

struct GlowCard<Content: View>: View {
    var padding: CGFloat = 16
    let content: Content

    init(padding: CGFloat = 16, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.content = content()
    }

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.vSurface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(Color.vStroke, lineWidth: 1)
            )
    }
}

// MARK: - Button styles

struct PrimaryGlowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 18)
            .padding(.vertical, 13)
            .frame(maxWidth: .infinity)
            .background(
                VGradient.accentHorizontal,
                in: RoundedRectangle(cornerRadius: 13, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
            )
            .violetGlow(radius: configuration.isPressed ? 6 : 14, opacity: configuration.isPressed ? 0.2 : 0.30)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(Color.vLavender)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.10), lineWidth: 1)
            )
            .opacity(configuration.isPressed ? 0.8 : 1)
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

struct DangerButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(Color.vDanger)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .background(Color.vDanger.opacity(0.10), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .strokeBorder(Color.vDanger.opacity(0.26), lineWidth: 1)
            )
            .opacity(configuration.isPressed ? 0.8 : 1)
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

// MARK: - States

struct LoadingIndicator: View {
    var label: String? = nil

    var body: some View {
        VStack(spacing: 12) {
            ProgressView()
                .progressViewStyle(.circular)
                .tint(Color.vLilac)
            if let label = label {
                Text(label)
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(Color.vTextSecondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
    }
}

struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 30, weight: .medium))
                .foregroundStyle(Color.vLilac)
                .frame(width: 84, height: 84)
                .background(Color.white.opacity(0.05), in: Circle())

            Text(title)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(Color.vText)
                .multilineTextAlignment(.center)

            Text(message)
                .font(.system(size: 13, weight: .regular))
                .foregroundStyle(Color.vTextSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .padding(.horizontal, 12)

            if let actionTitle = actionTitle, let action = action {
                Button(action: action) {
                    Text(actionTitle)
                }
                .buttonStyle(PrimaryGlowButtonStyle())
                .frame(maxWidth: 230)
                .padding(.top, 6)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
        .padding(.horizontal, 24)
    }
}

struct ErrorStateView: View {
    let message: String
    var retryTitle: String = "Try Again"
    let retry: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 28, weight: .medium))
                .foregroundStyle(Color.vLilac)
            Text("Something went wrong")
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(Color.vText)
            Text(message)
                .font(.system(size: 13, weight: .regular))
                .foregroundStyle(Color.vTextSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(3)

            Button(action: retry) {
                Text(retryTitle)
            }
            .buttonStyle(SecondaryButtonStyle())
            .frame(maxWidth: 200)
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 28)
        .padding(.vertical, 36)
    }
}

struct SkeletonRail: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(Color.white.opacity(0.05))
                .frame(width: 150, height: 20)
                .padding(.horizontal, 18)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 14) {
                    ForEach(0..<5, id: \.self) { _ in
                        VStack(alignment: .leading, spacing: 8) {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Color.white.opacity(0.05))
                                .frame(width: 128, height: 192)
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(Color.white.opacity(0.05))
                                .frame(width: 100, height: 11)
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(Color.white.opacity(0.035))
                                .frame(width: 64, height: 9)
                        }
                    }
                }
                .padding(.horizontal, 18)
            }
        }
    }
}

// MARK: - Status helpers

extension LibraryStatus {
    var tint: Color {
        switch self {
        case .watching: return .vLilac
        case .planning: return .vInfo
        case .completed: return .vSuccess
        case .paused: return .vGold
        case .dropped: return .vDanger
        }
    }
}

struct StatusBadge: View {
    let status: LibraryStatus

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: status.systemImage)
                .font(.system(size: 9, weight: .bold))
            Text(status.title)
                .font(.system(size: 11, weight: .semibold))
        }
        .foregroundStyle(status.tint)
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(status.tint.opacity(0.12), in: Capsule())
    }
}

// MARK: - Formatting

func formatClock(_ seconds: Double) -> String {
    guard seconds.isFinite, seconds >= 0 else { return "0:00" }
    let total = Int(seconds.rounded())
    let hours = total / 3600
    let minutes = (total % 3600) / 60
    let secs = total % 60
    if hours > 0 {
        return String(format: "%d:%02d:%02d", hours, minutes, secs)
    }
    return String(format: "%d:%02d", minutes, secs)
}
