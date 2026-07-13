import SwiftUI

/// Central design tokens, matched to the mockup's dark, gym-equipment look:
/// near-black charcoal background, warm amber/gold accent, condensed uppercase
/// labels. Exact values will be nudged once the mockup's CSS is available, but
/// these are close to the captured screens and used everywhere so a tweak is
/// one edit.
enum Theme {
    // MARK: Colors
    static let background = Color(hex: 0x141414)
    static let surface = Color(hex: 0x1E1E1E)
    static let surfaceRaised = Color(hex: 0x262626)
    static let stroke = Color(hex: 0x333333)

    static let accent = Color(hex: 0xC9A227)        // amber/gold (primary metric, CTAs)
    static let accentSteel = Color(hex: 0x6E90B0)   // muted steel-blue (secondary metric)
    static let positive = Color(hex: 0x5FB37A)
    static let warning = Color(hex: 0xE0B040)       // rest-timer amber

    static let textPrimary = Color(hex: 0xF2F2F2)
    static let textSecondary = Color(hex: 0x9A9A9A)
    static let textFaint = Color(hex: 0x6A6A6A)

    // MARK: Spacing
    static let pagePadding: CGFloat = 20
    static let cardRadius: CGFloat = 16
    static let cardPadding: CGFloat = 16
}

// MARK: - Typography

extension Font {
    /// Condensed uppercase label, e.g. "EST. 1RM", section sub-labels.
    static func ironLabel(_ size: CGFloat = 12) -> Font {
        .system(size: size, weight: .semibold, design: .rounded)
    }
    /// Big value readout, e.g. "188.2 lb".
    static func ironValue(_ size: CGFloat = 24) -> Font {
        .system(size: size, weight: .bold, design: .rounded)
    }
    /// Screen / section heading.
    static func ironHeading(_ size: CGFloat = 28) -> Font {
        .system(size: size, weight: .heavy, design: .rounded)
    }
}

extension View {
    /// Uppercase, letter-spaced faint label used throughout the mockup.
    func ironCaption() -> some View {
        self.font(.ironLabel(11))
            .tracking(1.2)
            .textCase(.uppercase)
            .foregroundStyle(Theme.textSecondary)
    }

    /// Standard raised card surface.
    func ironCard() -> some View {
        self.padding(Theme.cardPadding)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous)
                    .strokeBorder(Theme.stroke, lineWidth: 1)
            )
    }
}

// MARK: - Color hex helper

extension Color {
    init(hex: UInt, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: alpha
        )
    }
}
