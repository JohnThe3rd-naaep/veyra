import SwiftUI

// MARK: - Animated aurora background (Metal shader)

struct VeyraBackground: View {
    @AppStorage("auroraEnabled") private var auroraEnabled = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let width = Float(max(size.width, 1))
            let height = Float(max(size.height, 1))

            ZStack {
                Color.vBackground
                if auroraEnabled {
                    TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: reduceMotion)) { timeline in
                        let time: Float = reduceMotion
                            ? 18.0
                            : Float(timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 3600))
                        Rectangle()
                            .fill(Color.vBackground)
                            .colorEffect(
                                ShaderLibrary.veyraAurora(
                                    .float2(width, height),
                                    .float(time)
                                )
                            )
                    }
                } else {
                    staticFallback
                }
            }
            .frame(width: size.width, height: size.height)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    private var staticFallback: some View {
        ZStack {
            Color.vBackground
            RadialGradient(
                colors: [Color(hex: 0x7C3AED).opacity(0.34), Color.clear],
                center: UnitPoint(x: 0.92, y: 0.02),
                startRadius: 8,
                endRadius: 360
            )
            RadialGradient(
                colors: [Color(hex: 0x4C1D95).opacity(0.30), Color.clear],
                center: UnitPoint(x: 0.05, y: 0.62),
                startRadius: 8,
                endRadius: 340
            )
        }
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
                RemoteImage(url: fallbackURL)
                    .blur(radius: 28)
                    .scaleEffect(1.35)
                    .opacity(0.72)
                LinearGradient(
                    colors: [Color.vBackground.opacity(0.20), Color.vBackground.opacity(0.78)],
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
        AsyncImage(url: url, transaction: Transaction(animation: .easeInOut(duration: 0.25))) { phase in
            switch phase {
            case .success(let image):
                image
                    .resizable()
                    .scaledToFill()
                    .clipped()
            case .failure:
                placeholder
            case .empty:
                placeholder
            @unknown default:
                placeholder
            }
        }
    }

    private var placeholder: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: 0x1B1130), Color(hex: 0x0C0716)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Image(systemName: "sparkles.tv")
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(Color.vPurple.opacity(0.55))
        }
    }
}

// MARK: - Poster art

struct PosterArt: View {
    let url: URL?
    var cornerRadius: CGFloat = 14

    var body: some View {
        Color.clear
            .aspectRatio(2.0 / 3.0, contentMode: .fit)
            .overlay {
                RemoteImage(url: url)
            }
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.38), Color.white.opacity(0.05), Color.vPurple.opacity(0.32)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            }
    }
}

struct PosterCard: View {
    let media: Media
    var width: CGFloat = 128

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            PosterArt(url: media.coverURL)
                .frame(width: width, height: width * 1.5)
                .overlay(alignment: .bottomLeading) {
                    if let score = media.scoreText {
                        HStack(spacing: 3) {
                            Image(systemName: "star.fill")
                            Text(score)
                        }
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Color.vGold)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                        .background(.ultraThinMaterial, in: Capsule())
                        .overlay(Capsule().strokeBorder(Color.white.opacity(0.18), lineWidth: 1))
                        .padding(8)
                    }
                }

            Text(media.displayTitle)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.vText)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .frame(width: width, alignment: .leading)

            Text(media.metaLine)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(Color.vTextTertiary)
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
                            Text(score)
                        }
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(Color.vGold)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(.ultraThinMaterial, in: Capsule())
                        .overlay(Capsule().strokeBorder(Color.white.opacity(0.18), lineWidth: 1))
                        .padding(6)
                    }
                }

            Text(media.displayTitle)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.vText)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)

            Text(media.formatText)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(Color.vTextTertiary)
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
                    .font(.system(size: 28, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color.vText)
                if let subtitle = subtitle {
                    Text(subtitle)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Color.vTextTertiary)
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
        HStack(alignment: .top, spacing: 10) {
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(VGradient.accentHorizontal)
                .frame(width: 4, height: 20)
                .violetGlow(radius: 8, opacity: 0.55)
                .padding(.top, 1)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 19, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.vText)
                if let subtitle = subtitle {
                    Text(subtitle)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.vTextTertiary)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 18)
    }
}

// MARK: - Brand

/// The Veyra "V" mark: a glowing gradient V on a glassy violet tile.
struct VeyraGlyph: View {
    var size: CGFloat = 36

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0x7C3AED).opacity(0.88), Color(hex: 0x2E1065).opacity(0.92), Color(hex: 0x0B0518)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.30), Color.clear],
                        startPoint: .topLeading,
                        endPoint: .center
                    )
                )

            VMarkShape()
                .stroke(
                    LinearGradient(
                        colors: [Color.white, Color(hex: 0xE9D5FF), Color(hex: 0xA855F7)],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    style: StrokeStyle(lineWidth: size * 0.135, lineCap: .round, lineJoin: .round)
                )
                .padding(size * 0.24)
                .shadow(color: Color.vPurple.opacity(0.9), radius: size * 0.16, x: 0, y: 0)

            RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(0.78), Color.white.opacity(0.08), Color.vLilac.opacity(0.55)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: max(1, size * 0.03)
                )
        }
        .frame(width: size, height: size)
        .shadow(color: Color.vPurple.opacity(0.55), radius: size * 0.28, x: 0, y: size * 0.14)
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
        HStack(spacing: 10) {
            VeyraGlyph(size: 36)
            VStack(alignment: .leading, spacing: 1) {
                Text("VEYRA")
                    .font(.system(size: 21, weight: .black, design: .rounded))
                    .kerning(3.5)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color.white, Color.vLilac],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                Text("STREAM LIBRARY")
                    .font(.system(size: 7.5, weight: .heavy, design: .rounded))
                    .kerning(2.2)
                    .foregroundStyle(Color.vTextTertiary)
            }
        }
    }
}

// MARK: - Glass controls

struct CircleIconButton: View {
    let systemName: String
    var size: CGFloat = 38
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: size * 0.4, weight: .bold))
                .foregroundStyle(Color.vText)
                .frame(width: size, height: size)
                .background {
                    Circle().fill(.ultraThinMaterial)
                }
                .background {
                    Circle().fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.16), Color.white.opacity(0.02)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                }
                .overlay {
                    Circle().strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.48), Color.white.opacity(0.08), Color.vPurple.opacity(0.30)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
                }
                .shadow(color: Color.black.opacity(0.28), radius: 8, x: 0, y: 4)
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
                    .font(.system(size: 10, weight: .bold))
            }
            Text(title)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
        }
        .foregroundStyle(isSelected ? Color.white : Color.vTextSecondary)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background {
            if isSelected {
                Capsule().fill(VGradient.accentHorizontal)
            } else {
                Capsule().fill(.ultraThinMaterial)
            }
        }
        .overlay(
            Capsule().strokeBorder(
                LinearGradient(
                    colors: isSelected
                        ? [Color.white.opacity(0.55), Color.white.opacity(0.10)]
                        : [Color.white.opacity(0.30), Color.white.opacity(0.04)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                lineWidth: 1
            )
        )
        .shadow(color: isSelected ? Color.vPurple.opacity(0.45) : Color.black.opacity(0.16), radius: isSelected ? 10 : 5, x: 0, y: 4)
    }
}

// MARK: - Glass card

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
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(.ultraThinMaterial)
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color.white.opacity(0.11), Color.white.opacity(0.02), Color(hex: 0x8B5CF6).opacity(0.09)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.42), Color.white.opacity(0.06), Color.vPurple.opacity(0.38)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            }
            .shadow(color: Color.black.opacity(0.35), radius: 18, x: 0, y: 10)
            .shadow(color: Color.vPurple.opacity(0.10), radius: 22, x: 0, y: 8)
    }
}

// MARK: - Button styles

struct PrimaryGlowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .bold, design: .rounded))
            .foregroundStyle(.white)
            .padding(.horizontal, 18)
            .padding(.vertical, 13)
            .frame(maxWidth: .infinity)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .fill(VGradient.accentHorizontal)
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color.white.opacity(0.32), Color.white.opacity(0.04), Color.clear],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.65), Color.white.opacity(0.12), Color.white.opacity(0.25)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            }
            .violetGlow(radius: configuration.isPressed ? 8 : 18, opacity: configuration.isPressed ? 0.3 : 0.5)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold, design: .rounded))
            .foregroundStyle(Color.vLavender)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .fill(.ultraThinMaterial)
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color.white.opacity(0.14), Color.white.opacity(0.02), Color.vPurple.opacity(0.10)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.50), Color.white.opacity(0.08), Color.vPurple.opacity(0.40)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            }
            .shadow(color: Color.black.opacity(0.25), radius: 10, x: 0, y: 5)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

struct DangerButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .bold, design: .rounded))
            .foregroundStyle(Color.vDanger)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(.ultraThinMaterial)
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.vDanger.opacity(0.13))
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.vDanger.opacity(0.65), Color.vDanger.opacity(0.20)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            }
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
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
                .scaleEffect(1.2)
            if let label = label {
                Text(label)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.vTextTertiary)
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
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.vPurple.opacity(0.35), Color.clear],
                            center: .center,
                            startRadius: 4,
                            endRadius: 52
                        )
                    )
                    .frame(width: 110, height: 110)
                Image(systemName: icon)
                    .font(.system(size: 36, weight: .semibold))
                    .foregroundStyle(Color.vLilac)
            }

            Text(title)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(Color.vText)
                .multilineTextAlignment(.center)

            Text(message)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Color.vTextSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .padding(.horizontal, 12)

            if let actionTitle = actionTitle, let action = action {
                Button(action: action) {
                    Text(actionTitle)
                }
                .buttonStyle(PrimaryGlowButtonStyle())
                .frame(maxWidth: 220)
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
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(Color.vLilac)
            Text("Something went wrong")
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(Color.vText)
            Text(message)
                .font(.system(size: 13, weight: .medium))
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
                .fill(Color.white.opacity(0.06))
                .frame(width: 150, height: 20)
                .padding(.horizontal, 18)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 14) {
                    ForEach(0..<5, id: \.self) { _ in
                        VStack(alignment: .leading, spacing: 8) {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color.white.opacity(0.06))
                                .frame(width: 128, height: 192)
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(Color.white.opacity(0.06))
                                .frame(width: 100, height: 11)
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(Color.white.opacity(0.04))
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
                .font(.system(size: 11, weight: .bold, design: .rounded))
        }
        .foregroundStyle(status.tint)
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(status.tint.opacity(0.14), in: Capsule())
        .overlay(Capsule().strokeBorder(status.tint.opacity(0.4), lineWidth: 1))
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
