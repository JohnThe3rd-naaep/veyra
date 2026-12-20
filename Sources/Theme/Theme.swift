import SwiftUI
import UIKit

// MARK: - Palette

extension Color {
    init(hex: UInt, alpha: Double = 1) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }

    // Surfaces — near-black with a faint cool tint
    static let vBackground = Color(hex: 0x07060B)
    static let vBackgroundLift = Color(hex: 0x0C0B12)
    static let vSurface = Color(hex: 0x121118)
    static let vSurfaceHigh = Color(hex: 0x1A1822)

    // Hairline borders
    static let vStroke = Color.white.opacity(0.07)
    static let vStrokeStrong = Color(hex: 0x8B6DFF).opacity(0.42)

    // Violet accent ramp
    static let vPurple = Color(hex: 0x7C5CFF)
    static let vVeyra = Color(hex: 0x8B6DFF)
    static let vLilac = Color(hex: 0xB7A2FF)
    static let vLavender = Color(hex: 0xE4DDFF)

    // Text
    static let vText = Color(hex: 0xF4F2FA)
    static let vTextSecondary = Color(hex: 0xA7A1B8)
    static let vTextTertiary = Color(hex: 0x6F6A80)

    // Status
    static let vSuccess = Color(hex: 0x3DD68C)
    static let vDanger = Color(hex: 0xFB7185)
    static let vGold = Color(hex: 0xF5C451)
    static let vInfo = Color(hex: 0x60A5FA)
}

// MARK: - Gradients

enum VGradient {
    static let accent = LinearGradient(
        colors: [Color(hex: 0x6D4DF2), Color(hex: 0x8B6DFF), Color(hex: 0xA78BFA)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let accentHorizontal = LinearGradient(
        colors: [Color(hex: 0x6D4DF2), Color(hex: 0x8B6DFF)],
        startPoint: .leading,
        endPoint: .trailing
    )

    static let surface = LinearGradient(
        colors: [Color(hex: 0x15131D), Color(hex: 0x100E16)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

// MARK: - Glow

extension View {
    /// Soft coloured shadow for primary actions and the brand mark. Use sparingly.
    func violetGlow(color: Color = .vPurple, radius: CGFloat = 16, opacity: Double = 0.35) -> some View {
        self.shadow(color: color.opacity(opacity), radius: radius, x: 0, y: 6)
    }
}

// MARK: - UIKit appearance

enum VeyraAppearance {
    @MainActor
    static func configure() {
        // Solid, quiet tab bar with a hairline separator (no blur, no neon).
        let tab = UITabBarAppearance()
        tab.configureWithOpaqueBackground()
        tab.backgroundColor = UIColor(Color.vBackgroundLift)
        tab.shadowColor = UIColor(white: 1.0, alpha: 0.07)

        let normal = UIColor(Color.vTextTertiary)
        let selected = UIColor(Color.vLilac)
        let normalAttributes: [NSAttributedString.Key: Any] = [
            .foregroundColor: normal,
            .font: UIFont.systemFont(ofSize: 10, weight: .semibold)
        ]
        let selectedAttributes: [NSAttributedString.Key: Any] = [
            .foregroundColor: selected,
            .font: UIFont.systemFont(ofSize: 10, weight: .semibold)
        ]

        let item = UITabBarItemAppearance()
        item.normal.iconColor = normal
        item.normal.titleTextAttributes = normalAttributes
        item.selected.iconColor = selected
        item.selected.titleTextAttributes = selectedAttributes
        tab.stackedLayoutAppearance = item
        tab.inlineLayoutAppearance = item
        tab.compactInlineLayoutAppearance = item

        UITabBar.appearance().standardAppearance = tab
        UITabBar.appearance().scrollEdgeAppearance = tab
        UITabBar.appearance().unselectedItemTintColor = normal

        let nav = UINavigationBarAppearance()
        nav.configureWithTransparentBackground()
        nav.backgroundColor = .clear
        nav.titleTextAttributes = [.foregroundColor: UIColor(Color.vText)]
        nav.largeTitleTextAttributes = [.foregroundColor: UIColor(Color.vText)]
        UINavigationBar.appearance().standardAppearance = nav
        UINavigationBar.appearance().scrollEdgeAppearance = nav
        UINavigationBar.appearance().compactAppearance = nav
        UINavigationBar.appearance().tintColor = UIColor(Color.vLilac)
    }
}
