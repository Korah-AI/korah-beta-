# Korah Design Guide

How Korah looks, moves, and feels on iOS. Rewritten 2026-11 to match the web
app's flat neutral style (`korah-web/docs/UI-DESIGN-SYSTEM.md`, landing page
`korah-bot/index.html`, React sidebar `korah-bot/sidebar-react/`). When this
doc and the code disagree, the code wins: check the file named in the
section and fix the doc line.

Reference files:

- `Views/SAT/SATHomeView.swift`: neutral cards, filled tone cards, section
  headers, the study plan hero.
- `Views/SAT/SATRushView.swift`: wizard selection (resting flat, selected
  filled), the check/continue loop, the celebration grid.
- `DesignSystem/`: all tokens and shared components. Never hardcode a value
  that has a token.

The look in one line: **flat neutral surfaces, vivid solid colour.** Colour
lives in text, icons, and solid fills. Surfaces stay neutral.

---

## 1. Principles

- **Flat.** Cards are a solid surface with a 1pt hairline border. No
  gradients, glows, glass blur on content, gradient text, coloured shadows,
  decorative blobs, or translucent tint washes.
- **Colourful through solid tones.** Titles, icons, buttons, chips, and
  headline cards carry a tone at full strength. A card is neutral unless it
  is a headline card, which is a solid tone fill with white content.
- **Sentence case.** No uppercase, no letter-spaced labels (see
  COPY_GUIDE.md).
- **Motion on interaction.** Presses scale, state changes animate. No
  ambient loops (pulse, shimmer, breathing, float). The exceptions are the
  star background and the chat thinking indicator.

---

## 2. Tokens (`DesignSystem/AppColors.swift`)

### Neutrals

| Token | Dark | Light | Use |
|---|---|---|---|
| `kBackground` | `#000` | `#fff` | Page |
| `kBackgroundSecondary` | `#0a0a0a` | `#fafafa` | Secondary page areas |
| `kSurface` | `#121212` | `#fff` | Cards, panels, modals |
| `kSurfaceElevated` | `#1a1a1a` | `#f4f4f5` | Inputs, chips, tracks, rows inside a card, skeletons |
| `kBorder` | `#242424` | `#e4e4e7` | Hairline borders, dividers |
| `kSeparator` | `#1a1a1a` | `#efeff1` | Subtle separators |
| `kTextPrimary` / `kTextSecondary` / `kTextTertiary` | `#fff` / `#8b8b8b` / `#6b6b6b` | `#09090b` / `#6c6c76` / `#9b9ba3` | Text |
| `kGlow` | clear | clear | Off. Never add halos. |

`kCardGrey`, `kCardGreyRaised`, `kCardGreyStroke`, `kCardInk`,
`kCardInkSoft` (auth and onboarding cards) now alias `kSurface`,
`kSurfaceElevated`, `kBorder`, `kTextPrimary`, `kTextSecondary`.

### Tones

One solid colour per tone. Dark uses the 500 shade, light the 600 shade, so
the same colour works as text on the page and as a fill under white text.

| Token | Dark | Light |
|---|---|---|
| `kBlue` | `#3b82f6` | `#2563eb` |
| `kGreen` | `#22c55e` | `#16a34a` |
| `kAmber` | `#f59e0b` | `#d97706` |
| `kPink` | `#ec4899` | `#db2777` |
| `kOrange` | `#f97316` | `#ea580c` |
| `kTeal` | `#14b8a6` | `#0d9488` |
| `kRed` | `#ef4444` | `#dc2626` |

- `kTonePalette` is `[blue, orange, teal, pink, amber, green, red]`. Rotate by
  index (`palette[i % palette.count]`) so neighbours never match, and key by a
  stable id so colours do not shuffle on re-render.
- Semantic aliases: `kAccent` = blue (purple is retired), `kSuccess` = green,
  `kWarning` / `kGold` = amber, `kError` = red.
- Subjects: Reading and Writing is blue, Math is green. Keep that on every
  screen.
- Difficulty: Easy green (`leaf.fill`), Medium amber (`flame.fill`), Hard
  red (`bolt.fill`).
- White text on amber and green fills is weak (about 2:1). Keep it large and
  bold there; no small body copy on those fills.
- `SATAccent` (`Views/Chat/SATChatTheme.swift`) wraps a tone: `.solid` is the
  tone, `.tint` is `kSurfaceElevated`, `.border` is `kBorder`.

---

## 3. Surfaces and cards

| Pattern | Recipe | Where |
|---|---|---|
| Flat panel | `.kPanel(cornerRadius:)`: `kSurface` + 1pt `kBorder` | Any plain card, passage boxes, chat bubbles |
| Section card | `SATGradientCard(title:, tint:)`: flat panel, title and icon in the tone, body in neutral text | Score journey, Ask Korah, analytics cards |
| Filled tone card | `SATGradientCard(..., filled: true)`: solid tone fill, white title and content, SF Symbol watermark bottom-right at 25% white | Countdown, stat tiles, Today's focus, momentum, study tip |
| Hero card | Solid tone fill, white content, SF Symbol watermark, white CTA pill with tone text | Study plan, Practice rush, Adaptive set |
| Logo watermark card | `.satCard(tint:)`: flat panel with the tilted Korah logo at 12% | Skeletons, legacy cards |
| Plain card | `.satDarkCard()`: flat panel at radius 22 | Study plan events, calendar |

Rules:

- Inside a filled card, set every text and icon to `.white` explicitly and
  use `SATCardButton(..., onFill: true)` (white button, tone text).
- Neutral card buttons: `SATCardButton(title:, tint:)` (tone fill, white
  text).
- Rows inside a card use `kSurfaceElevated`. Do not nest translucent fills.
- Small tone icon tile: a solid tone square with a white glyph (resting), or
  a white square with a tone glyph (when the parent is selected or filled).
- Corners are `.continuous`. Chips `Capsule()`, inputs and options 12, cards
  16 to 22, hero cards and modals 20 to 32, full-width buttons 14.
- Adjacent cards never share a tone.

---

## 4. Components

### Buttons

- `.kPrimary`: solid `kAccent` fill, white label.
- `.kSecondary`: `kSurface` fill, `kBorder` stroke, blue label;
  `kSurfaceElevated` while pressed.
- `.kGhost`: blue text only.
- `.kPink` (`SATPlayerView.swift`): solid pink, for Check answer.
- Wizard footers: solid fill in the step's tone (`stepTint`).
- Any custom button: `.buttonStyle(KPressStyle())` for the shared press
  scale (`SATCard.swift`).
- Disabled: `.opacity(0.4)`, still visible.

### Selection (wizards, chips, filters)

- Resting: `kSurface` with `kBorder`, tone icon tile, neutral text.
- Selected: solid tone fill, white text, white icon tile with tone glyph,
  `checkmark.circle.fill`, `scaleEffect(1.01)`.
- Filter chips in the bank: active is a solid blue capsule with white text.
- Skill chips on a selected (filled) card: outlined white when off, white
  fill with tone text when on.

### Inputs

`kSurface` or `kSurfaceElevated` fill, `kBorder` stroke, radius 12. Correct
and wrong states swap the stroke to green or red.

### Modals and popups

Backdrop `Color.black.opacity(0.6)`, no blur. Card `kSurface`, `kBorder`
stroke, shadow `black 45%, radius 16, y 12`. Enter with
`.scale(scale: 0.97).combined(with: .opacity)`. Destructive icon: solid red
circle with a white glyph. Use `KConfirmationPopup` before building a new one.

### Progress and charts

Tracks are `kSurfaceElevated`, fills are a solid tone. Gridlines `kBorder`.
Opacity is fine for encoding data (difficulty shading in the trend chart,
heatmap levels), never for decoration.

### Loading, empty, error

- Loading: `SkeletonBox` / `SATQuestionSkeleton` / `SATProfileSkeleton`:
  static `kSurfaceElevated` blocks, no shimmer.
- Empty: SF Symbol in a tone, one short line, one action.
- Error: same shape with Retry.
- Wrong answer: reveal, never scold. Green fill on the correct option, red
  on the picked one, explanation card on `kSurface` with a green or red
  stroke.

### Tab bar (`MainTabView.swift`, `KorahApp.setupTabBarAppearance`)

System Liquid Glass bar (`configureWithDefaultBackground`). Each tab owns a
tone on its icon in every state, like the web sidebar destinations: Home
blue, Practice orange, Ask Korah teal, Analytics pink, Profile green. Icons
are `UIImage.withTintColor(_, renderingMode: .alwaysOriginal)`. Labels are
`kTextPrimary` when selected and `kTextSecondary` otherwise. Do not add
`.tint()` to the TabView (cold-launch bug, see the comment there).

### Glass

Liquid Glass stays only on system chrome: the tab bar and the floating chat
toolbar (`.satGlassBar()`). Content cards are never glass; `kGlassEffect` was
replaced by `kPanel`.

### Background

`.kBackground(withStars: true)` on tab roots: solid `kBackground` with
`TwinklingStarsBackground` (white stars and shooting stars, no purple).
`.kBackground()` alone is the solid page colour.

---

## 5. Typography (`DesignSystem/AppTypography.swift`)

Plus Jakarta Sans via `Font.k*`. Never `.font(.system(...))` for text;
system sizes are fine for SF Symbols.

| Style | Use |
|---|---|
| `.kLargeTitle` | Screen titles, greeting, celebration headline |
| `.kTitle` / `.kTitle2` / `.kTitle3` | Hero titles, wizard questions, card titles |
| `.kHeadline` | Section headers, row titles |
| `.kBody` / `.kBodyBold` | Body, button labels |
| `.kSubheadline` / `.kFootnote` | Blurbs, secondary lines, small card labels |
| `.kCaption` / `.kCaption2` | Chips, meta lines |

- Timers `.monospacedDigit()`, changing numbers
  `.contentTransition(.numericText())`.
- Stat values that might overflow: `.lineLimit(1).minimumScaleFactor(0.7)`.
- No `.uppercased()`, `.textCase(.uppercase)`, `.tracking()` or
  `.kerning()` on labels.

---

## 6. Motion (`KAnimation` in AppTheme.swift)

Near-critically damped springs that settle without a visible overshoot, the
iOS match for the web's `cubic-bezier(.23, 1, .32, 1)`.

| Preset | Spring | Use |
|---|---|---|
| `.quick` | response 0.25, damping 0.9 | Presses, selections, toggles, tint changes |
| `.standard` | response 0.35, damping 0.9 | Step and page changes, progress fills |
| `.smooth` | response 0.45, damping 0.92 | Larger movements |

- Press: `scaleEffect(0.98)` (`KPressStyle`, all K button styles).
- Selected cards: `scaleEffect(1.01)`.
- Modals and popovers: fade plus scale from 0.97.
- `.snappy(duration: 0.2...0.3)` for numeric read-outs; `.linear` only for
  time itself (the rush countdown bar).
- Entrances may stage with `Task.sleep` between `withAnimation` calls
  (onboarding demos), as a one-shot.
- No `.repeatForever` except the star background, the chat thinking
  indicator, and the streaming cursor.
- Every tap pairs with a haptic: `Haptics.selection()` for picks,
  `.light()` for small toggles, `.medium()` for advancing, `.success()` /
  `.error()` for answer results.

---

## 7. Don't

- Don't use `LinearGradient` or `RadialGradient` for surfaces, buttons, or
  text.
- Don't fill with `tone.opacity(0.1...0.3)`. Use `kSurfaceElevated` or the
  solid tone.
- Don't add coloured shadows or glows. Neutral shadows only, on modals and
  popovers.
- Don't use the old purple (`#7c3aed`, `#8b5cf6`) or system colours
  (`.teal`, `.pink`, `.orange`, `.blue`). Use the tone tokens.
- Don't put `.white` text on a neutral surface; it disappears in light mode.
- Don't use implicit members like `.foregroundStyle(.kTeal)`; tones live on
  `Color`, so write `Color.kTeal`.
- Don't use em dashes in any user-facing string (see COPY_GUIDE.md).

New screen checklist: search your diff for `Gradient`, `opacity(0.`,
`shadow(color:`, `Material`, `uppercase`, `tracking`, `kerning`,
`repeatForever`, and `Color(red:` before you finish, then check dark mode,
light mode, and Dynamic Type.

---

## 8. Known leftovers

- Deferred screens (`Views/Study`, `Views/Scanner`, `Views/ToDo`,
  `Views/Tasks`) were only touched to keep them compiling. They still use
  raw `Color.adaptive(light: .Light.accent, ...)` calls, accent tints and
  glows. Restyle them when they come back into navigation.
- `Theme.swift` keeps legacy helpers (`korahGradientBackground`,
  `korahCard`).
- The study plan generating screen keeps its floating mascot loop
  (`FloatingModifier`).
- `KHoldToConfirmButton` draws a white label on `kSurface` before the hold
  fills it, which is hard to read in light mode.
- Value placeholders still show `—` for empty stats.
