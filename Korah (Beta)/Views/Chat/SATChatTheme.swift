import SwiftUI

// MARK: - SAT Chat Palette
//
// One tone per category, matching the web's flat chips: the tone colours the
// icon and label, the chip itself is a neutral surface with a hairline border.
// No gradients, no translucent tint fills.

/// One tone plus the neutral surface + border its chip sits on.
struct SATAccent: Equatable {
    let solid: Color
    let tint: Color
    let border: Color

    init(_ tone: Color) {
        self.solid = tone
        self.tint = .kSurfaceElevated
        self.border = .kBorder
    }
}

extension SATAccent {
    /// Desmos & data
    static let sky = SATAccent(.kTeal)
    /// Practice / correct
    static let emerald = SATAccent(.kGreen)
    /// Score & streaks
    static let gold = SATAccent(.kAmber)
    /// Reading
    static let pink = SATAccent(.kPink)
    /// Strategy
    static let blue = SATAccent(.kBlue)
    /// Destructive
    static let red = SATAccent(.kRed)

    /// Rotating palette used to color suggestion chips (mirrors the starter cards).
    static let palette: [SATAccent] = [.sky, .emerald, .gold, .pink, .blue]
}

// MARK: - Liquid Glass toolbar

extension View {
    /// Apple's Liquid Glass, tinted darker to sit over the app's deep-purple base.
    /// Falls back to a material only on OS versions without `glassEffect`.
    @ViewBuilder
    func satGlassBar(cornerRadius: CGFloat = CornerRadius.xl) -> some View {
        if #available(iOS 18.0, *) {
            self
                .glassEffect(
                    Glass.regular.tint(Color.adaptive(
                        light: Color.black.opacity(0.02),
                        dark: Color.black.opacity(0.16)
                    )),
                    in: .rect(cornerRadius: cornerRadius)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .stroke(Color.kBorder, lineWidth: 0.5)
                )
        } else {
            self
                .background(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(.ultraThinMaterial)
                        .overlay(
                            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                                .fill(Color.adaptive(light: .Light.surface, dark: .Dark.background).opacity(0.12))
                        )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .stroke(Color.kBorder, lineWidth: 0.5)
                )
        }
    }
}

// MARK: - SAT Starter Prompt

/// A welcome-screen starter, each with its own category color and SF icon —
/// mirrors the SAT-specific quick prompts on the web `sat/math-chat.html`.
struct SATStarter: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let subtitle: String
    let prompt: String
    let icon: String
    let accent: SATAccent

    static let all: [SATStarter] = [
        SATStarter(
            title: "Solve faster with Desmos",
            subtitle: "Graphing tricks for the math section",
            prompt: "Show me how to use the Desmos calculator to solve SAT math problems faster, with a clear example.",
            icon: "function",
            accent: .sky
        ),
        SATStarter(
            title: "Give me a practice problem",
            subtitle: "A hard SAT algebra question, step by step",
            prompt: "Give me a challenging SAT-style algebra problem and walk me through solving it step by step.",
            icon: "pencil.and.ruler",
            accent: .emerald
        ),
        SATStarter(
            title: "Boost my score",
            subtitle: "Pacing, guessing & time-saving tips",
            prompt: "What are the best strategies to raise my digital SAT score? Cover pacing, guessing, and common traps.",
            icon: "chart.line.uptrend.xyaxis",
            accent: .gold
        ),
        SATStarter(
            title: "Reading & Writing help",
            subtitle: "Evidence, grammar & vocab in context",
            prompt: "Teach me strategies for the SAT Reading & Writing section — how to handle evidence, grammar, and vocabulary-in-context questions.",
            icon: "text.book.closed",
            accent: .pink
        )
    ]
}
