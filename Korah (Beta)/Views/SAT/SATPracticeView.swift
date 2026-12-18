import SwiftUI

// MARK: - Practice tab
// Practice hub: a Practice Rush hero, difficulty filter chips, per-section
// domain cards with your accuracy, and an adaptive set built from the
// questions you've been missing.

struct SATPracticeView: View {
    @State private var bank = SATBankStore.shared
    /// Difficulty chip selection; nil = All.
    @State private var difficulty: String?
    @State private var missedIds: [String] = []
    @State private var startQuery: SATQuery?
    @State private var showBank = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.md) {
                    header

                    subtitle

                    rushHero

                    difficultyChips

                    sectionCard(SATCatalog.english, icon: "book.fill", tone: .kBlue)
                    sectionCard(SATCatalog.math, icon: "sum", tone: .kGreen)

                    adaptiveSetCard

                    Spacer(minLength: 40)
                }
                .padding(.horizontal, Spacing.md)
                .padding(.top, Spacing.xs)
            }
            .kBackground(withStars: true)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(item: $startQuery) { query in
                SATPlayerView(query: query)
            }
            .navigationDestination(isPresented: $showBank) {
                SATBankView()
            }
            .task {
                await bank.loadIfNeeded()
                await loadMissed()
            }
            .refreshable {
                await bank.loadStats(force: true)
                await bank.loadProgress()
                await loadMissed()
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .center, spacing: Spacing.sm) {
            Text("Practice")
                .font(.kLargeTitle)
                .foregroundStyle(Color.kTextPrimary)
            Spacer(minLength: 0)
            bankButton
        }
    }

    private var bankButton: some View {
        Button {
            showBank = true
            Haptics.light()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "square.stack.3d.up.fill")
                    .font(.subheadline.weight(.bold))
                Text("Go to question bank")
                    .font(.kSubheadline.weight(.bold))
                Image(systemName: "chevron.down")
                    .font(.caption2.weight(.bold))
            }
            .foregroundStyle(Color.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(Capsule().fill(Self.chipBlue))
        }
        .buttonStyle(KPressStyle())
    }

    // MARK: - Subtitle

    private var subtitle: some View {
        Text(bank.stats.map { "\($0.totalQuestions)+ real College Board questions." }
             ?? "Real College Board questions.")
            .font(.kSubheadline)
            .foregroundStyle(Color.kTextSecondary)
    }

    // MARK: - Practice Rush hero

    private var rushHero: some View {
        NavigationLink {
            SATRushView()
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: "bolt.fill")
                        .font(.caption.weight(.bold))
                    Text("Practice rush")
                        .font(.kFootnote.weight(.bold))
                }
                .foregroundStyle(.white)

                Text("Jump into a rush")
                    .font(.kTitle2.weight(.bold))
                    .foregroundStyle(.white)

                Text("Short-term studying · streaks · instant feedback")
                    .font(.kFootnote)
                    .foregroundStyle(.white)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.lg)
            .background(heroFill(Color.kOrange, watermark: "bolt.fill"))
        }
        .buttonStyle(KPressStyle())
    }

    // MARK: - Difficulty chips

    private var difficultyChips: some View {
        HStack(spacing: Spacing.xs) {
            difficultyChip(label: "All", code: nil)
            ForEach(SATCatalog.difficulties, id: \.code) { entry in
                difficultyChip(label: entry.label, code: entry.code)
            }
        }
    }

    private func difficultyChip(label: String, code: String?) -> some View {
        let selected = difficulty == code
        let color = Self.chipColor(code)
        return Button {
            withAnimation(KAnimation.quick) { difficulty = code }
            Haptics.selection()
        } label: {
            Text(label)
                .font(.kSubheadline.weight(.semibold))
                .foregroundStyle(selected ? Color.white : color)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 9)
                .background(Capsule().fill(selected ? color : Color.kSurface))
                .overlay(Capsule().stroke(selected ? color : Color.kBorder, lineWidth: 1))
        }
        .buttonStyle(KPressStyle())
    }

    /// All → blue, Easy → green, Medium → orange, Hard → red.
    private static func chipColor(_ code: String?) -> Color {
        switch code {
        case "E": return chipGreen
        case "M": return chipOrange
        case "H": return chipRed
        default:  return chipBlue
        }
    }

    // MARK: - Section cards (all four domains each)

    private func sectionCard(_ section: SATSectionInfo, icon: String, tone: Color) -> some View {
        VStack(spacing: 0) {
            // Header: title and icon in the section tone
            HStack(spacing: Spacing.sm) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(SATCatalog.sectionLabels[section.key] ?? section.label)
                        .font(.kTitle3.weight(.bold))
                        .foregroundStyle(tone)
                    Text(headerLine(for: section))
                        .font(.kCaption)
                        .foregroundStyle(Color.kTextSecondary)
                }
                Spacer()
                Image(systemName: icon)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(tone)
                    )
            }
            .padding(Spacing.md)

            // Domain rows
            ForEach(Array(section.domains.enumerated()), id: \.element.id) { _, domain in
                Divider().overlay(Color.kBorder)
                domainRow(domain: domain, tone: tone)
            }
        }
        .kPanel(cornerRadius: CornerRadius.xl)
        .clipShape(RoundedRectangle(cornerRadius: CornerRadius.xl, style: .continuous))
    }

    private func headerLine(for section: SATSectionInfo) -> String {
        let count = section.domains.reduce(0) { $0 + questionCount(forDomain: $1.code) }
        return count > 0
            ? "\(section.domains.count) domains · \(count) questions"
            : "\(section.domains.count) domains"
    }

    private func domainRow(domain: SATDomainInfo, tone: Color) -> some View {
        Button {
            showBank = true
            Haptics.medium()
        } label: {
            HStack(spacing: Spacing.sm) {
                Text(domain.name)
                    .font(.kSubheadline.weight(.medium))
                    .foregroundStyle(Color.kTextPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Spacer(minLength: Spacing.sm)

                let accuracy = accuracy(forDomain: domain)
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.kSurfaceElevated)
                    Capsule()
                        .fill(tone)
                        .frame(width: 64 * CGFloat(accuracy ?? 0) / 100)
                }
                .frame(width: 64, height: 6)

                Text(accuracy.map { "\($0)%" } ?? "—")
                    .font(.kCaption.monospacedDigit())
                    .foregroundStyle(Color.kTextTertiary)
                    .frame(width: 38, alignment: .trailing)
            }
            .padding(.horizontal, Spacing.md)
            .padding(.vertical, Spacing.sm + 2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Adaptive set (questions you've been missing)

    private var adaptiveSetCard: some View {
        Button {
            guard !missedIds.isEmpty else { return }
            startQuery = SATQuery(questionIds: Array(missedIds.shuffled().prefix(10)))
            Haptics.medium()
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: "target")
                        .font(.caption.weight(.bold))
                    Text("Adaptive set")
                        .font(.kFootnote.weight(.bold))
                }
                .foregroundStyle(.white)

                Text(missedIds.isEmpty ? "Retry your misses" : "Drill your weak spots")
                    .font(.kTitle2.weight(.bold))
                    .foregroundStyle(.white)

                Text(missedIds.isEmpty
                     ? "Miss a question and it'll land here to retry."
                     : "\(min(10, missedIds.count)) questions · targets what you've missed")
                    .font(.kFootnote)
                    .foregroundStyle(.white)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.lg)
            .background(heroFill(Color.kAmber, watermark: "target"))
            .opacity(missedIds.isEmpty ? 0.4 : 1)
        }
        .buttonStyle(KPressStyle())
        .disabled(missedIds.isEmpty)
    }

    private func loadMissed() async {
        let missed = (try? await SATAnalyticsService.shared.getMissedBySection()) ?? (english: [], math: [])
        missedIds = missed.english + missed.math
    }

    // MARK: - Stats helpers (respect the difficulty chip without touching
    // the shared bank filter state)

    private func questionCount(forDomain code: String) -> Int {
        guard let stats = bank.stats else { return 0 }
        guard let difficulty else { return stats.domainBreakdown[code] ?? 0 }
        return stats.domainBreakdownByDifficulty[code]?.count(for: [difficulty]) ?? 0
    }

    /// Accuracy (0–100) across a domain's skills, or nil if unattempted.
    private func accuracy(forDomain domain: SATDomainInfo) -> Int? {
        var attempts = 0, correct = 0
        for skill in domain.skills {
            guard let stat = bank.skillProgress[skill.code] else { continue }
            if let difficulty {
                if let bucket = stat.byDifficulty?[difficulty] {
                    attempts += bucket.attempts
                    correct += bucket.correct
                }
            } else {
                attempts += stat.attempts
                correct += stat.correct
            }
        }
        guard attempts > 0 else { return nil }
        return Int((Double(correct) / Double(attempts) * 100).rounded())
    }

    // MARK: - Filled hero background

    /// Solid tone card with a large SF Symbol watermark in the corner.
    private func heroFill(_ tone: Color, watermark: String) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: CornerRadius.xl, style: .continuous)
                .fill(tone)
            Image(systemName: watermark)
                .font(.system(size: 88, weight: .bold))
                .foregroundStyle(Color.white.opacity(0.25))
                .offset(x: 16, y: 16)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
        }
        .clipShape(RoundedRectangle(cornerRadius: CornerRadius.xl, style: .continuous))
    }

    // MARK: - Palette

    // Difficulty chip colours: All / Easy / Medium / Hard.
    private static var chipBlue: Color { .kBlue }
    private static var chipGreen: Color { .kGreen }
    private static var chipOrange: Color { .kOrange }
    private static var chipRed: Color { .kRed }
}
