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

    // Deep black with a violet tint
    static let vBackground = Color(hex: 0x05030A)
    static let vBackgroundLift = Color(hex: 0x0A0614)
    static let vSurface = Color(hex: 0x120B20)
    static let vSurfaceHigh = Color(hex: 0x1A1030)

    // Borders
    static let vStroke = Color.white.opacity(0.08)
    static let vStrokeStrong = Color(hex: 0xA855F7).opacity(0.35)

    // Purple accent ramp
    static let vPurple = Color(hex: 0x8B5CF6)
    static let vVeyra = Color(hex: 0xA855F7)
    static let vLilac = Color(hex: 0xC084FC)
    static let vLavender = Color(hex: 0xE9D5FF)

    // Text
    static let vText = Color(hex: 0xF5F3FF)
    static let vTextSecondary = Color(hex: 0xA79FC2)
    static let vTextTertiary = Color(hex: 0x6E6688)

    // Status
    static let vSuccess = Color(hex: 0x34D399)
    static let vDanger = Color(hex: 0xFB7185)
    static let vGold = Color(hex: 0xFBBF24)
    static let vInfo = Color(hex: 0x60A5FA)
}

// MARK: - Gradients

enum VGradient {
    static let accent = LinearGradient(
        colors: [Color(hex: 0x6D28D9), Color(hex: 0x8B5CF6), Color(hex: 0xC084FC)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let accentHorizontal = LinearGradient(
        colors: [Color(hex: 0x7C3AED), Color(hex: 0xA855F7)],
        startPoint: .leading,
        endPoint: .trailing
    )

    static let surface = LinearGradient(
        colors: [Color(hex: 0x1B1130).opacity(0.95), Color(hex: 0x0E0819).opacity(0.95)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

// MARK: - Glow

extension View {
    func violetGlow(color: Color = .vPurple, radius: CGFloat = 18, opacity: Double = 0.45) -> some View {
        self.shadow(color: color.opacity(opacity), radius: radius, x: 0, y: 8)
    }
}

// MARK: - UIKit appearance

enum VeyraAppearance {
    @MainActor
    static func configure() {
        // Glass tab bar: translucent ultra-thin dark blur with a violet tint.
        let tab = UITabBarAppearance()
        tab.configureWithDefaultBackground()
        tab.backgroundEffect = UIBlurEffect(style: .systemUltraThinMaterialDark)
        tab.backgroundColor = UIColor(red: 0.035, green: 0.02, blue: 0.075, alpha: 0.42)
        tab.shadowColor = UIColor(Color.vPurple.opacity(0.30))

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
        UITabBar.appearance().isTranslucent = true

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
