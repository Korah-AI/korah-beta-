import SwiftUI

// MARK: - Thinking Preview View

/// Shown inside the assistant bubble until the first answer chunk arrives.
/// A shimmering cycling label plus the model's live thought summary in a
/// collapsible, muted, italic block.
struct ThinkingPreviewView: View {
    let thoughts: String

    @State private var startDate = Date()
    @State private var isExpanded = true

    private static let phrases = [
        "Cooking up",
        "Combobulating",
        "Thinking super duper hard",
        "Brainstorming",
        "Crunching numbers",
        "Connecting the dots",
        "On it",
        "Doing the math",
        "Figuring it out"
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            TimelineView(.periodic(from: startDate, by: 0.7)) { context in
                ShimmerText(text: label(at: context.date))
                    .accessibilityLabel("Korah is thinking")
            }

            if !thoughts.isEmpty {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { isExpanded.toggle() }
                } label: {
                    HStack(spacing: Spacing.xxs) {
                        Text(isExpanded ? "Hide thinking" : "Show thinking")
                        Image(systemName: "chevron.down")
                            .rotationEffect(.degrees(isExpanded ? 180 : 0))
                        Spacer(minLength: 0)
                    }
                    .font(.kCaption)
                    .foregroundStyle(Color.kTextTertiary)
                    .frame(minHeight: 28)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")

                if isExpanded {
                    Text(thoughts)
                        .font(.kSubheadline)
                        .italic()
                        .foregroundStyle(Color.kTextTertiary)
                        .kLineSpacing()
                        .transition(.opacity)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Dots step every 0.7s and the phrase changes about every 5s, like the web chat.
    private func label(at date: Date) -> String {
        let tick = max(0, Int(date.timeIntervalSince(startDate) / 0.7))
        let phrase = Self.phrases[(tick / 7) % Self.phrases.count]
        return phrase + String(repeating: ".", count: tick % 3 + 1)
    }
}

// MARK: - Shimmer Text

private struct ShimmerText: View {
    let text: String

    @State private var phase: CGFloat = -0.6
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Text(text)
            .font(.kBody.weight(.semibold))
            .foregroundStyle(Color.kTextTertiary)
            .overlay {
                GeometryReader { geo in
                    LinearGradient(
                        colors: [.clear, Color.kTextPrimary, .clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: geo.size.width * 0.5)
                    .offset(x: geo.size.width * phase)
                }
                .mask(Text(text).font(.kBody.weight(.semibold)))
            }
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.linear(duration: 1.1).repeatForever(autoreverses: false)) {
                    phase = 1.1
                }
            }
    }
}
