import SwiftUI

// MARK: - Theme Mode

/// App appearance mode selection
enum ThemeMode: String, CaseIterable, Identifiable {
    case system = "System"
    case light = "Light"
    case dark = "Dark"
    
    var id: String { rawValue }
    
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
    
    var icon: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light: return "sun.max.fill"
        case .dark: return "moon.fill"
        }
    }
}

// MARK: - Theme Manager

/// Observable theme manager for app-wide appearance control
@MainActor
@Observable
final class ThemeManager {
    
    /// Shared instance for app-wide access
    static let shared = ThemeManager()
    
    /// Current theme mode (persisted)
    var themeMode: ThemeMode {
        didSet {
            UserDefaults.standard.set(themeMode.rawValue, forKey: "AppThemeMode")
        }
    }
    
    /// Whether to use true black for OLED dark mode
    var useTrueBlack: Bool {
        didSet {
            UserDefaults.standard.set(useTrueBlack, forKey: "AppUseTrueBlack")
        }
    }
    
    /// Current color scheme based on theme mode
    var colorScheme: ColorScheme? {
        themeMode.colorScheme
    }
    
    private init() {
        // Load saved preferences
        let savedMode = UserDefaults.standard.string(forKey: "AppThemeMode") ?? "System"
        self.themeMode = ThemeMode(rawValue: savedMode) ?? .system
        self.useTrueBlack = UserDefaults.standard.bool(forKey: "AppUseTrueBlack")
    }
}

// MARK: - Theme View Modifier

struct ThemeModifier: ViewModifier {
    @Environment(ThemeManager.self) private var themeManager
    
    func body(content: Content) -> some View {
        content
            .preferredColorScheme(themeManager.colorScheme)
    }
}

extension View {
    /// Apply theme settings to this view
    func withTheme() -> some View {
        self.modifier(ThemeModifier())
    }
}

// MARK: - Background Modifiers

extension View {
    
    /// Apply the solid Korah page background, optionally with the star field
    func kBackground(withStars: Bool = false) -> some View {
        self.background(
            Group {
                if withStars {
                    TwinklingStarsBackground(starCount: 80)
                } else {
                    Color.kBackground
                        .ignoresSafeArea()
                }
            }
        )
    }
    
    /// Apply a surface background for cards
    func kSurfaceBackground() -> some View {
        self.background(
            RoundedRectangle(cornerRadius: CornerRadius.card, style: .continuous)
                .fill(Color.kSurface)
        )
    }
    
    /// Apply an elevated surface background
    func kElevatedBackground() -> some View {
        self.background(
            RoundedRectangle(cornerRadius: CornerRadius.card, style: .continuous)
                .fill(Color.kSurfaceElevated)
        )
    }
    
    /// The flat panel every card sits on: a solid `kSurface` fill with a
    /// hairline `kBorder` stroke. No blur, glass or tint.
    func kPanel(cornerRadius: CGFloat = CornerRadius.card) -> some View {
        self
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color.kSurface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(Color.kBorder, lineWidth: 1)
            )
    }
}

// MARK: - Card Modifier

extension View {
    
    /// Padded flat card
    func kCard(cornerRadius: CGFloat = CornerRadius.card) -> some View {
        self
            .padding(Spacing.md)
            .kPanel(cornerRadius: cornerRadius)
    }
    
    /// Card filled with the accent tone, for white content
    func kAccentCard() -> some View {
        self
            .padding(Spacing.md)
            .background(
                RoundedRectangle(cornerRadius: CornerRadius.card, style: .continuous)
                    .fill(Color.kAccent)
            )
    }
}

// MARK: - Button Styles

/// Primary button: a solid blue fill with white text.
struct KPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.kHeadline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: ComponentSize.Button.medium)
            .background(
                RoundedRectangle(cornerRadius: CornerRadius.button, style: .continuous)
                    .fill(Color.kAccent)
            )
            .opacity(isEnabled ? 1 : 0.4)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(KAnimation.quick, value: configuration.isPressed)
    }
}

/// Secondary button: neutral surface, hairline border, blue label.
struct KSecondaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.kHeadline)
            .foregroundStyle(Color.kAccent)
            .frame(maxWidth: .infinity)
            .frame(height: ComponentSize.Button.medium)
            .background(
                RoundedRectangle(cornerRadius: CornerRadius.button, style: .continuous)
                    .fill(configuration.isPressed ? Color.kSurfaceElevated : Color.kSurface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: CornerRadius.button, style: .continuous)
                    .stroke(Color.kBorder, lineWidth: 1)
            )
            .opacity(isEnabled ? 1 : 0.4)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(KAnimation.quick, value: configuration.isPressed)
    }
}

/// Text button in the accent tone
struct KGhostButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.kSubheadline)
            .foregroundStyle(Color.kAccent)
            .padding(.horizontal, Spacing.sm)
            .padding(.vertical, Spacing.xs)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(KAnimation.quick, value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == KPrimaryButtonStyle {
    static var kPrimary: KPrimaryButtonStyle { KPrimaryButtonStyle() }
}

extension ButtonStyle where Self == KSecondaryButtonStyle {
    static var kSecondary: KSecondaryButtonStyle { KSecondaryButtonStyle() }
}

extension ButtonStyle where Self == KGhostButtonStyle {
    static var kGhost: KGhostButtonStyle { KGhostButtonStyle() }
}

// MARK: - Haptics

enum Haptics {
    
    /// Light impact feedback
    static func light() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
    }
    
    /// Medium impact feedback
    static func medium() {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
    }
    
    /// Success feedback
    static func success() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }
    
    /// Error feedback
    static func error() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.error)
    }
    
    /// Selection feedback
    static func selection() {
        let generator = UISelectionFeedbackGenerator()
        generator.selectionChanged()
    }
}

// MARK: - Animation Constants

enum KAnimation {
    // Near-critically damped springs: they settle without a visible
    // overshoot, matching the web's cubic-bezier(.23, 1, .32, 1) ease.

    /// Presses, selections, toggles, tint changes
    static let quick = Animation.spring(response: 0.25, dampingFraction: 0.9)
    
    /// Step and page changes, progress fills
    static let standard = Animation.spring(response: 0.35, dampingFraction: 0.9)
    
    /// Larger movements
    static let smooth = Animation.spring(response: 0.45, dampingFraction: 0.92)
}

// MARK: - Glass Effect Container Helper

/// Container for multiple glass effects (uses Apple's GlassEffectContainer on iOS 18+)
struct KGlassEffectContainer<Content: View>: View {
    let spacing: CGFloat
    let content: Content
    
    init(spacing: CGFloat = 20.0, @ViewBuilder content: () -> Content) {
        self.spacing = spacing
        self.content = content()
    }
    
    var body: some View {
        if #available(iOS 18.0, *) {
            GlassEffectContainer(spacing: spacing) {
                content
            }
        } else {
            // Fallback for iOS 17 and earlier - just render content normally
            content
        }
    }
}
