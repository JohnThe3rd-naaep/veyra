import SwiftUI

// MARK: - Background

struct VioletBackground: View {
    var body: some View {
        ZStack {
            Color.vBackground
            GeometryReader { proxy in
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color(hex: 0x7C3AED).opacity(0.34), Color.clear],
                            center: .center,
                            startRadius: 8,
                            endRadius: 250
                        )
                    )
                    .frame(width: 520, height: 520)
                    .position(x: proxy.size.width * 0.92, y: -30)
                    .blur(radius: 24)

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color(hex: 0x4C1D95).opacity(0.30), Color.clear],
                            center: .center,
                            startRadius: 8,
                            endRadius: 230
                        )
                    )
                    .frame(width: 480, height: 480)
                    .position(x: 10, y: proxy.size.height * 0.6)
                    .blur(radius: 32)
            }
        }
        .ignoresSafeArea()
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
                    .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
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
                        .background(Color.black.opacity(0.58), in: Capsule())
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
                        .background(Color.black.opacity(0.62), in: Capsule())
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

// MARK: - Controls

struct BrandMark: View {
    var body: some View {
        HStack(spacing: 9) {
            ZStack {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(VGradient.accent)
                    .frame(width: 32, height: 32)
                    .violetGlow(radius: 12, opacity: 0.6)
                Image(systemName: "play.fill")
                    .font(.system(size: 12, weight: .black))
                    .foregroundStyle(.white)
                    .offset(x: 1)
            }
            Text("VIOLET")
                .font(.system(size: 21, weight: .black, design: .rounded))
                .kerning(3)
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color.white, Color.vLilac],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
        }
    }
}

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
                .background(.ultraThinMaterial, in: Circle())
                .overlay(Circle().strokeBorder(Color.white.opacity(0.12), lineWidth: 1))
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
                Capsule().fill(Color.vSurface.opacity(0.9))
            }
        }
        .overlay(
            Capsule().strokeBorder(
                isSelected ? Color.white.opacity(0.22) : Color.vStroke,
                lineWidth: 1
            )
        )
        .shadow(color: isSelected ? Color.vPurple.opacity(0.45) : Color.clear, radius: 10, x: 0, y: 4)
    }
}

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
            .background(VGradient.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(Color.vStroke, lineWidth: 1)
            )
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
            .background(VGradient.accentHorizontal, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
            )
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
            .background(Color.vSurface.opacity(0.9), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Color.vStrokeStrong, lineWidth: 1)
            )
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
            .background(Color.vDanger.opacity(0.12), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .strokeBorder(Color.vDanger.opacity(0.35), lineWidth: 1)
            )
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
                .fill(Color.vSurface)
                .frame(width: 150, height: 20)
                .padding(.horizontal, 18)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 14) {
                    ForEach(0..<5, id: \.self) { _ in
                        VStack(alignment: .leading, spacing: 8) {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color.vSurface)
                                .frame(width: 128, height: 192)
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(Color.vSurface)
                                .frame(width: 100, height: 11)
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(Color.vSurface.opacity(0.6))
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
