import SwiftUI

// MARK: - Shared SAT card styling
// The flat card used across all SAT screens (Home, Profile, Practice,
// Question Bank): a solid `kSurface` fill with a hairline `kBorder`, plus a
// faint Korah logo watermark tucked into the corner. Colour lives in the
// title, icons and buttons, never in the card surface.
// Centralized here so every screen renders cards identically.

extension View {
    /// Flat card with the logo watermark. `tint` is kept for call sites that
    /// pass a tone; the surface itself stays neutral. `solid` is unused now
    /// that every card is opaque.
    func satCard(tint: Color, cornerRadius: CGFloat = 22, logo: String = "newlogo3", solid: Bool = false) -> some View {
        self
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(Color.kSurface)
                    Image(logo)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 130, height: 130)
                        .rotationEffect(.degrees(-12))
                        .offset(x: 34, y: 26)
                        .opacity(0.12)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                }
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            )
            // Clip the content itself, not just the background, so any
            // oversized child can't visually spill past the rounded border.
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(Color.kBorder, lineWidth: 1)
            )
    }

    /// The plain SAT card: flat `kSurface` with a hairline border.
    func satDarkCard(cornerRadius: CGFloat = 22) -> some View {
        self
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color.kSurface)
            )
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(Color.kBorder, lineWidth: 1)
            )
    }
}

// MARK: - Section card

/// The standard dashboard card. Neutral by default: a flat `kSurface` card
/// with the title and icon in the tone colour and body text in the neutral
/// text tokens.
///
/// `filled: true` makes it a headline card (countdown, stats, focus, tip):
/// the whole card is the solid tone with white text, plus a large SF Symbol
/// watermark in the corner. Content inside a filled card should use `.white`
/// and pair buttons with `SATCardButton(onFill: true)`.
struct SATGradientCard<Content: View>: View {
    let title: String
    var subtitle: String? = nil
    var systemImage: String? = nil
    /// An asset catalog image to use for the header icon instead of an SF
    /// Symbol (e.g. the Korah logo). Takes priority over `systemImage`.
    var iconImage: String? = nil
    let tint: Color
    var cornerRadius: CGFloat = 22
    /// Shrinks the header title/icon for tightly-packed grid tiles (e.g. the
    /// "My Stats" bento grid).
    var compact: Bool = false
    var filled: Bool = false
    let content: Content

    init(title: String, subtitle: String? = nil, systemImage: String? = nil, iconImage: String? = nil,
         tint: Color, cornerRadius: CGFloat = 22, compact: Bool = false, filled: Bool = false,
         @ViewBuilder content: () -> Content) {
        self.title = title
        self.subtitle = subtitle
        self.systemImage = systemImage
        self.iconImage = iconImage
        self.tint = tint
        self.cornerRadius = cornerRadius
        self.compact = compact
        self.filled = filled
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: compact ? Spacing.xs : Spacing.sm) {
            HStack(alignment: .top, spacing: Spacing.sm) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(compact ? .kFootnote.weight(.bold) : .kTitle3.weight(.bold))
                        .foregroundStyle(filled ? Color.white : tint)
                        .lineLimit(compact ? 1 : nil)
                        .minimumScaleFactor(compact ? 0.85 : 1)
                        .fixedSize(horizontal: false, vertical: true)
                    if let subtitle {
                        Text(subtitle)
                            .font(.kCaption)
                            .foregroundStyle(filled ? Color.white : Color.kTextSecondary)
                    }
                }
                Spacer(minLength: 8)
                if !filled {
                    if let iconImage {
                        Image(iconImage)
                            .resizable()
                            .scaledToFit()
                            .frame(width: compact ? 18 : 24, height: compact ? 18 : 24)
                    } else if let systemImage {
                        Image(systemName: systemImage)
                            .font(compact ? .caption.weight(.semibold) : .headline.weight(.semibold))
                            .foregroundStyle(tint)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(compact ? Spacing.sm : Spacing.md)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(filled ? tint : Color.kSurface)
                if filled, let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: compact ? 56 : 88, weight: .bold))
                        .foregroundStyle(Color.white.opacity(0.25))
                        .offset(x: compact ? 12 : 16, y: compact ? 12 : 16)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                }
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .stroke(filled ? tint : Color.kBorder, lineWidth: 1)
        )
    }
}

/// The solid call-to-action button at the bottom of a `SATGradientCard`:
/// tone fill with white text, or white with tone text on a filled card.
struct SATCardButton: View {
    let title: String
    var systemImage: String = "arrow.right"
    let tint: Color
    var onFill: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Text(title)
                Image(systemName: systemImage)
                    .font(.footnote.weight(.bold))
            }
            .font(.kSubheadline.weight(.bold))
            .foregroundStyle(onFill ? tint : Color.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous).fill(onFill ? Color.white : tint)
            )
        }
        .buttonStyle(KPressStyle())
        .padding(.top, 2)
    }
}

/// Plain button style that only adds the shared press scale.
struct KPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(KAnimation.quick, value: configuration.isPressed)
    }
}
