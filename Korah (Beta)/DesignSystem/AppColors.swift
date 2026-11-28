import SwiftUI

// MARK: - Color Tokens

/// Semantic color tokens that adapt to light/dark mode.
/// Mirrors the web app's flat neutral tokens (korah-bot/app/korah-chat.css,
/// docs/UI-DESIGN-SYSTEM.md in korah-web). Surfaces are neutral; colour lives
/// in text, icons and solid fills (the tones below).
/// Usage: Color.kBackground, Color.kSurface, etc.
extension Color {

    // MARK: - Backgrounds (--bg / --bg2)

    static var kBackground: Color {
        .adaptive(light: .Light.background, dark: .Dark.background)
    }

    static var kBackgroundSecondary: Color {
        .adaptive(light: .Light.backgroundSecondary, dark: .Dark.backgroundSecondary)
    }

    // MARK: - Surfaces (--sf / --sf2)

    /// Cards, panels, modals.
    static var kSurface: Color {
        .adaptive(light: .Light.surface, dark: .Dark.surface)
    }

    /// Inputs, chips, tracks, rows inside a card.
    static var kSurfaceElevated: Color {
        .adaptive(light: .Light.surfaceElevated, dark: .Dark.surfaceElevated)
    }

    // MARK: - Card tokens (onboarding + auth)

    /// Cards that float on the star background (onboarding slides, the
    /// login/signup bento). They now follow the neutral surfaces like every
    /// other card.
    static var kCardGrey: Color { kSurface }
    /// Controls sitting on top of a `kCardGrey` card.
    static var kCardGreyRaised: Color { kSurfaceElevated }
    static var kCardGreyStroke: Color { kBorder }
    static var kCardInk: Color { kTextPrimary }
    static var kCardInkSoft: Color { kTextSecondary }

    // MARK: - Text (--tx / --tx2 / --tx3)

    static var kTextPrimary: Color {
        .adaptive(light: .Light.textPrimary, dark: .Dark.textPrimary)
    }

    static var kTextSecondary: Color {
        .adaptive(light: .Light.textSecondary, dark: .Dark.textSecondary)
    }

    static var kTextTertiary: Color {
        .adaptive(light: .Light.textTertiary, dark: .Dark.textTertiary)
    }

    // MARK: - Tones
    //
    // One solid colour per tone, used for tone text, icons and fills under
    // white text. Dark uses the 500 shade, light the 600 shade so the same
    // colour reads on white and still carries white text.

    static var kBlue: Color {
        .adaptive(light: Color(red: 0.145, green: 0.388, blue: 0.922),   // #2563eb
                  dark: Color(red: 0.231, green: 0.510, blue: 0.965))    // #3b82f6
    }

    static var kGreen: Color {
        .adaptive(light: Color(red: 0.086, green: 0.639, blue: 0.290),   // #16a34a
                  dark: Color(red: 0.133, green: 0.773, blue: 0.369))    // #22c55e
    }

    static var kAmber: Color {
        .adaptive(light: Color(red: 0.851, green: 0.467, blue: 0.024),   // #d97706
                  dark: Color(red: 0.961, green: 0.620, blue: 0.043))    // #f59e0b
    }

    static var kPink: Color {
        .adaptive(light: Color(red: 0.859, green: 0.153, blue: 0.467),   // #db2777
                  dark: Color(red: 0.925, green: 0.282, blue: 0.600))    // #ec4899
    }

    static var kOrange: Color {
        .adaptive(light: Color(red: 0.918, green: 0.345, blue: 0.047),   // #ea580c
                  dark: Color(red: 0.976, green: 0.451, blue: 0.086))    // #f97316
    }

    static var kTeal: Color {
        .adaptive(light: Color(red: 0.051, green: 0.580, blue: 0.533),   // #0d9488
                  dark: Color(red: 0.078, green: 0.722, blue: 0.651))    // #14b8a6
    }

    static var kRed: Color {
        .adaptive(light: Color(red: 0.863, green: 0.149, blue: 0.149),   // #dc2626
                  dark: Color(red: 0.937, green: 0.267, blue: 0.267))    // #ef4444
    }

    /// Rotate by index so adjacent items never share a tone.
    static let kTonePalette: [Color] = [.kBlue, .kOrange, .kTeal, .kPink, .kAmber, .kGreen, .kRed]

    // MARK: - Accent
    //
    // The old purple brand accent is retired. kAccent now resolves to blue,
    // the default tone, so existing callers pick up the new look.

    static var kAccent: Color { kBlue }

    static var kAccentLight: Color { kBlue }

    static var kAccentAlt: Color { kPink }

    static var kAccentUser: Color { kBlue }

    static var kAccentAssistant: Color { kSurface }

    // MARK: - Semantic

    static var kSuccess: Color { kGreen }

    static var kWarning: Color { kAmber }

    /// Gold accent, same as kWarning but named to match the web token
    static var kGold: Color { kWarning }

    static var kError: Color { kRed }

    // MARK: - Mood (--mg / --my / --mr)

    static var kMoodGreen: Color {
        .adaptive(light: Color(red: 0.086, green: 0.639, blue: 0.290),   // #16a34a
                  dark: Color(red: 0.133, green: 0.773, blue: 0.369))    // #22c55e
    }

    static var kMoodYellow: Color {
        .adaptive(light: Color(red: 0.792, green: 0.541, blue: 0.016),   // #ca8a04
                  dark: Color(red: 0.918, green: 0.702, blue: 0.031))    // #eab308
    }

    static var kMoodRed: Color {
        .adaptive(light: Color(red: 0.863, green: 0.149, blue: 0.149),   // #dc2626
                  dark: Color(red: 0.937, green: 0.267, blue: 0.267))    // #ef4444
    }

    // MARK: - Borders (--bd / --bd2)

    static var kSeparator: Color {
        .adaptive(light: .Light.separator, dark: .Dark.separator)
    }

    static var kBorder: Color {
        .adaptive(light: .Light.border, dark: .Dark.border)
    }

    /// Off, like the web's --glow. Kept so older shadows render nothing.
    static var kGlow: Color { .clear }
}

// MARK: - Raw values

extension Color {

    /// Light mode neutrals (zinc, matching the web light theme)
    enum Light {
        static let background = Color.white                                         // #fff
        static let backgroundSecondary = Color(red: 0.980, green: 0.980, blue: 0.980) // #fafafa
        static let surface = Color.white                                            // #fff
        static let surfaceElevated = Color(red: 0.957, green: 0.957, blue: 0.961)   // #f4f4f5

        static let textPrimary = Color(red: 0.035, green: 0.035, blue: 0.043)       // #09090b
        static let textSecondary = Color(red: 0.424, green: 0.424, blue: 0.463)     // #6c6c76
        static let textTertiary = Color(red: 0.608, green: 0.608, blue: 0.639)      // #9b9ba3

        static let separator = Color(red: 0.937, green: 0.937, blue: 0.945)         // #efeff1
        static let border = Color(red: 0.894, green: 0.894, blue: 0.906)            // #e4e4e7

        // Tone raw values, kept for callers that build Color.adaptive by hand
        static let accent = Color(red: 0.145, green: 0.388, blue: 0.922)           // #2563eb blue
        static let accentLight = accent
        static let success = Color(red: 0.086, green: 0.639, blue: 0.290)          // #16a34a
        static let warning = Color(red: 0.851, green: 0.467, blue: 0.024)          // #d97706
        static let error = Color(red: 0.863, green: 0.149, blue: 0.149)            // #dc2626
        static let info = accent
        static let glow = Color.clear
    }

    /// Dark mode neutrals (true black page, #121212 cards)
    enum Dark {
        static let background = Color.black                                         // #000
        static let backgroundSecondary = Color(red: 0.039, green: 0.039, blue: 0.039) // #0a0a0a
        static let surface = Color(red: 0.071, green: 0.071, blue: 0.071)           // #121212
        static let surfaceElevated = Color(red: 0.102, green: 0.102, blue: 0.102)   // #1a1a1a

        static let textPrimary = Color.white                                        // #fff
        static let textSecondary = Color(red: 0.545, green: 0.545, blue: 0.545)     // #8b8b8b
        static let textTertiary = Color(red: 0.420, green: 0.420, blue: 0.420)     // #6b6b6b

        static let separator = Color(red: 0.102, green: 0.102, blue: 0.102)         // #1a1a1a
        static let border = Color(red: 0.141, green: 0.141, blue: 0.141)            // #242424

        static let accent = Color(red: 0.231, green: 0.510, blue: 0.965)           // #3b82f6 blue
        static let accentLight = accent
        static let success = Color(red: 0.133, green: 0.773, blue: 0.369)          // #22c55e
        static let warning = Color(red: 0.961, green: 0.620, blue: 0.043)          // #f59e0b
        static let error = Color(red: 0.937, green: 0.267, blue: 0.267)            // #ef4444
        static let info = accent
        static let glow = Color.clear
    }
}

// MARK: - Adaptive Colors (Programmatic light/dark)

extension Color {
    
    /// Creates an adaptive color that changes based on color scheme
    static func adaptive(light: Color, dark: Color) -> Color {
        Color(UIColor { traitCollection in
            switch traitCollection.userInterfaceStyle {
            case .dark:
                return UIColor(dark)
            default:
                return UIColor(light)
            }
        })
    }
}

// MARK: - Shadow Styles

extension View {
    
    /// Subtle shadow for cards
    func kShadowSubtle() -> some View {
        self.shadow(
            color: Color.black.opacity(0.06),
            radius: 8,
            x: 0,
            y: 4
        )
    }
    
    /// Medium shadow for elevated surfaces
    func kShadowMedium() -> some View {
        self.shadow(
            color: Color.black.opacity(0.1),
            radius: 16,
            x: 0,
            y: 8
        )
    }
    
    /// Strong shadow for modals and popovers
    func kShadowStrong() -> some View {
        self.shadow(
            color: Color.black.opacity(0.15),
            radius: 24,
            x: 0,
            y: 12
        )
    }
}
