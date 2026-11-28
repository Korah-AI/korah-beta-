import SwiftUI
import Combine

// MARK: - SAT Home ("Home" tab)
// A dashboard-style landing screen: greeting + daily quote, a live exam
// countdown, quick stats, score journey, today's focus (weakness), momentum,
// and a Learn & Prep section (rotating strategy tips + word of the day).
// All figures are backed by the user's Firestore SAT analytics.

struct SATHomeView: View {
    /// Switches the app to the Profile tab, which now hosts the progress
    /// dashboard that used to live behind `HomeDestination.dashboard`.
    var onOpenProfile: () -> Void = {}
    /// Switches the app to the Ask Korah (chat) tab.
    var onOpenChat: () -> Void = {}

    @Environment(AuthManager.self) private var authManager

    /// Live study plan (drives the planner card's two states).
    private var planService: StudyPlanService { .shared }

    // Live analytics
    @State private var totals = SATTotals()
    @State private var profile: SATProfile?
    @State private var savedIds: [String] = []
    @State private var missedIds: [String] = []
    @State private var topWeakness: SATAnalyticsService.SkillSuggestion?
    @State private var todayCount = 0
    @State private var todayXP = 0

    // UI state
    @State private var path = NavigationPath()
    @State private var staging: SATStagingConfig?
    @State private var now = Date()
    @State private var tipIndex = 0
    @State private var vocabIndex = 0
    @State private var vocabRevealed = false

    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.lg) {
                    hero
                    countdownCard
                    studyPlanCard
                    statsSection
                    askKorahCard
                    scoreJourneyCard
                    focusSection
                    momentumCard
                    learnAndPrepSection
                    Spacer(minLength: 32)
                }
                .padding(.horizontal, Spacing.md)
                .padding(.top, Spacing.xs)
            }
            .kBackground(withStars: true)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: HomeDestination.self) { dest in
                switch dest {
                case .bank:      SATBankView()
                case .rush:      SATRushView()
                case .practice(let plan): SATPlayerView(query: plan.query)
                case .planSetup:
                    StudyPlanSetupView(onDone: {
                        path.removeLast()
                        path.append(HomeDestination.plan)
                    })
                case .plan:
                    StudyPlanView(onCreateNew: {
                        path.removeLast()
                        path.append(HomeDestination.planSetup)
                    })
                }
            }
            .task {
                planService.startListening()
                await load()
            }
            .refreshable { await load() }
            .onReceive(ticker) { now = $0 }
            .overlay {
                if let staging {
                    SATStagingPopup(
                        config: staging,
                        onStart: { ids in path.append(HomeDestination.practice(PracticePlan(questionIds: ids))) },
                        onClose: { self.staging = nil }
                    )
                }
            }
            .animation(.spring(response: 0.35, dampingFraction: 0.85), value: staging != nil)
        }
    }

    // MARK: - Hero

    private var hero: some View {
        HStack(alignment: .top, spacing: Spacing.md) {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(greeting),")
                    .font(.kLargeTitle)
                    .foregroundStyle(Color.kTextPrimary)
                Text(displayName)
                    .font(.kLargeTitle)
                    .foregroundStyle(Color.kTextPrimary)
                (Text("\"\(dailyQuote.text)\" ").italic().foregroundColor(.kTextPrimary)
                    + Text("· \(dailyQuote.author)").foregroundColor(.kTextTertiary))
                    .font(.kSubheadline)
                    .padding(.top, 8)
            }

            Image("newlogo2")
                .resizable()
                .scaledToFit()
                .frame(width: 104, height: 104)
        }
        .padding(.top, Spacing.xs)
    }

    // MARK: - Countdown

    private var countdownCard: some View {
        SATGradientCard(title: "Time left to SAT exam",
                        subtitle: examDate.formatted(.dateTime.weekday(.wide).month(.wide).day()),
                        systemImage: "calendar",
                        tint: .kAmber,
                        filled: true) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.md) {
                countdownUnit(countdown.days, "days")
                countdownUnit(countdown.hours, "hrs", pad: true)
                countdownUnit(countdown.minutes, "min", pad: true)
                countdownUnit(countdown.seconds, "sec", pad: true)
            }

            SATCardButton(title: "Start a practice set", tint: .kAmber, onFill: true) {
                path.append(HomeDestination.practice(PracticePlan(limit: 10, random: true)))
            }
        }
    }

    private func countdownUnit(_ value: Int, _ label: String, pad: Bool = false) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 3) {
            Text(pad ? String(format: "%02d", value) : "\(value)")
                .font(.jakarta(34, relativeTo: .largeTitle).weight(.heavy))
                .foregroundStyle(.white)
                .monospacedDigit()
            Text(label)
                .font(.kCaption.weight(.semibold))
                .foregroundStyle(.white)
        }
    }

    // MARK: - Study plan

    /// Filled tone card for the study planner. Before a plan exists it invites
    /// you to create one; afterwards it flips to "Check out your study plan."
    private var studyPlanCard: some View {
        let hasPlan = planService.plan != nil
        return Button {
            path.append(hasPlan ? HomeDestination.plan : HomeDestination.planSetup)
            Haptics.medium()
        } label: {
            VStack(spacing: Spacing.sm) {
                HStack(spacing: 6) {
                    Image(systemName: "calendar.badge.clock")
                        .font(.caption.weight(.bold))
                    Text("Study plan")
                        .font(.kFootnote.weight(.bold))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, alignment: .leading)

                Image("newlogo2")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 84, height: 84)

                Text(hasPlan ? "Check out your study plan." : "Create a study plan")
                    .font(.kTitle.weight(.bold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)

                Text(hasPlan ? studyPlanSubtitle
                             : "Get a personalized plan built around your test date and skill level.")
                    .font(.kSubheadline)
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 6) {
                    Text(hasPlan ? "Open my study plan" : "Create my study plan")
                    Image(systemName: "arrow.right")
                        .font(.footnote.weight(.bold))
                }
                .font(.kSubheadline.weight(.bold))
                .foregroundStyle(Self.planTone)
                .padding(.horizontal, Spacing.lg)
                .padding(.vertical, 12)
                .background(Capsule().fill(.white))
                .padding(.top, Spacing.xs)
            }
            .frame(maxWidth: .infinity)
            .padding(Spacing.lg)
            .background(
                RoundedRectangle(cornerRadius: CornerRadius.xl, style: .continuous)
                    .fill(Self.planTone)
            )
        }
        .buttonStyle(KPressStyle())
        .animation(KAnimation.quick, value: hasPlan)
    }

    /// One line about the next scheduled session, so the card stays useful.
    private var studyPlanSubtitle: String {
        guard let plan = planService.plan else { return "" }
        let todayKey = StudyPlanDates.dayString(now)
        guard let next = plan.sessions.first(where: { $0.date >= todayKey && !$0.completed }),
              let date = StudyPlanDates.date(from: next.date) else {
            return "Every session counts. Keep it rolling!"
        }
        let dayLabel = Calendar.current.isDateInToday(date)
            ? "Today"
            : date.formatted(.dateTime.weekday(.wide))
        return "Up next: \(next.skillName) · \(dayLabel) at \(next.startTimeLabel)"
    }

    // MARK: - Stats

    private var statsSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            sectionHeader("My stats", systemImage: "chart.bar.fill", tint: .kBlue)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: Spacing.sm), GridItem(.flexible())],
                      spacing: Spacing.sm) {
                statTile(label: "Questions attempted",
                         value: "\(totals.answered)",
                         icon: "checkmark.circle.fill",
                         tint: .kBlue,
                         caption: totals.answered > 0 ? nil : "Nothing yet",
                         hint: totals.answered > 0 ? "Review now →" : nil,
                         enabled: totals.answered > 0,
                         action: {
                            staging = SATStagingConfig(
                                title: "Questions attempted",
                                systemImage: "checkmark.circle.fill",
                                tint: .kBlue,
                                load: { await SATStaging.attempted() })
                         })

                statTile(label: "Current accuracy",
                         value: totals.answered > 0 ? "\(Int((totals.accuracy * 100).rounded()))%" : "—",
                         icon: "chart.bar.fill",
                         tint: .kGreen,
                         hint: "View progress →",
                         action: { onOpenProfile() })

                statTile(label: "Saved questions",
                         value: "\(savedIds.count)",
                         icon: "bookmark.fill",
                         tint: .kAmber,
                         caption: savedIds.isEmpty ? "Nothing saved yet" : nil,
                         hint: savedIds.isEmpty ? nil : "Review now →",
                         enabled: !savedIds.isEmpty,
                         action: {
                            staging = SATStagingConfig(
                                title: "Saved questions",
                                systemImage: "bookmark.fill",
                                tint: .kAmber,
                                load: { await SATStaging.bookmarks() })
                         })

                statTile(label: "Recent errors",
                         value: "\(missedIds.count)",
                         icon: "clock.arrow.circlepath",
                         tint: .kRed,
                         caption: missedIds.isEmpty ? "No errors yet" : nil,
                         hint: missedIds.isEmpty ? nil : "Fix them now →",
                         enabled: !missedIds.isEmpty,
                         action: {
                            staging = SATStagingConfig(
                                title: "Recent errors",
                                systemImage: "clock.arrow.circlepath",
                                tint: .kRed,
                                load: { await SATStaging.errors() })
                         })
            }
        }
    }

    /// A uniform, compact stat tile — every card in the "My Stats" grid uses
    /// this same shape (label, big value, optional caption) so the grid reads
    /// as one neat block instead of mismatched card heights.
    private func statTile(label: String, value: String, icon: String, tint: Color,
                          caption: String? = nil, hint: String? = nil, enabled: Bool = true,
                          action: @escaping () -> Void) -> some View {
        Button(action: action) {
            SATGradientCard(title: label, systemImage: icon, tint: tint, compact: true, filled: true) {
                Text(value)
                    .font(.jakarta(24, relativeTo: .title2).weight(.bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)

                if let caption {
                    Text(caption)
                        .font(.kCaption)
                        .foregroundStyle(.white)
                }

                if let hint {
                    Text(hint)
                        .font(.kCaption.weight(.bold))
                        .foregroundStyle(.white)
                }
            }
        }
        .buttonStyle(KPressStyle())
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.4)
    }

    // MARK: - Ask Korah

    private var askKorahCard: some View {
        SATGradientCard(title: "Ask Korah for help on a problem",
                        subtitle: "Your AI tutor, on demand",
                        systemImage: "bubble.left.and.bubble.right.fill",
                        tint: .kPink) {
            (Text("Snap a photo or type your question into ").foregroundColor(.kTextSecondary)
                + Text("Ask Korah").foregroundColor(.kTextPrimary).bold()
                + Text(" for step-by-step help.").foregroundColor(.kTextSecondary))
                .font(.kSubheadline)
                .fixedSize(horizontal: false, vertical: true)

            SATCardButton(title: "Ask Korah", tint: .kPink) {
                onOpenChat()
            }
        }
    }

    // MARK: - Score Journey

    private var scoreJourneyCard: some View {
        SATGradientCard(title: "Score journey",
                        systemImage: "chart.line.uptrend.xyaxis",
                        tint: .kGreen) {
            scoreRow(label: "Reading & Writing",
                     current: profile?.englishScore, goal: profile?.englishGoal,
                     tint: .kBlue)
            scoreRow(label: "Math",
                     current: profile?.mathScore, goal: profile?.mathGoal,
                     tint: .kGreen)

            SATCardButton(title: hasGoals ? "Update your score goals" : "Set your score goals",
                          tint: .kGreen) {
                onOpenProfile()
            }
        }
    }

    private func scoreRow(label: String, current: Int?, goal: Int?, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(label)
                    .font(.kCaption.weight(.bold))
                    .foregroundStyle(tint)
                Spacer()
                Text("\(current.map(String.init) ?? "—") / \(goal.map(String.init) ?? "—")")
                    .font(.kSubheadline.weight(.semibold))
                    .foregroundStyle(Color.kTextPrimary)
            }
            ScoreBar(fraction: scoreFraction(current: current, goal: goal), tint: tint)
        }
    }

    // MARK: - Today's Focus

    private var focusSection: some View {
        SATGradientCard(title: "Today's focus",
                        subtitle: "Your #1 weakness to fix",
                        systemImage: "target",
                        tint: .kRed,
                        filled: true) {
            Text(focusTitle)
                .font(.kTitle3.weight(.bold))
                .foregroundStyle(.white)
            Text(focusSubtitle)
                .font(.kSubheadline)
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)

            SATCardButton(title: "Start practicing", tint: .kRed, onFill: true) {
                let query = focusPlan.query
                staging = SATStagingConfig(
                    title: focusTitle,
                    systemImage: "target",
                    tint: .kRed,
                    load: { await SATStaging.bank(query) })
            }
        }
    }

    // MARK: - Momentum

    private var momentumCard: some View {
        SATGradientCard(title: "Today's momentum",
                        systemImage: "clock.fill",
                        tint: .kBlue,
                        filled: true) {
            HStack(spacing: Spacing.xxl) {
                momentumStat(value: "\(todayCount)", label: "Questions")
                momentumStat(value: "\(todayXP)", label: "XP earned")
            }

            Text(todayCount > 0 ? "Nice work. Keep the streak alive."
                                : "Start practicing to build momentum.")
                .font(.kFootnote)
                .foregroundStyle(.white)

            SATCardButton(title: "Jump into a rush", tint: .kBlue, onFill: true) {
                path.append(HomeDestination.rush)
            }
        }
    }

    private func momentumStat(value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.jakarta(28, relativeTo: .title).weight(.bold))
                .foregroundStyle(.white)
            Text(label)
                .font(.kCaption.weight(.semibold))
                .foregroundStyle(.white)
        }
    }

    // MARK: - Learn & Prep

    private var learnAndPrepSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            sectionHeader("Learn & prep", systemImage: "lightbulb.fill", tint: .kAmber)
            tipCard
            wordOfDayCard
        }
    }

    private var tipCard: some View {
        let tip = Self.tips[tipIndex]
        return SATGradientCard(title: "Study tip",
                               subtitle: tip.category,
                               systemImage: tip.icon,
                               tint: .kAmber,
                               filled: true) {
            Text(tip.body)
                .font(.kSubheadline)
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 6) {
                ForEach(Self.tips.indices, id: \.self) { i in
                    Capsule()
                        .fill(Color.white.opacity(i == tipIndex ? 1 : 0.4))
                        .frame(width: i == tipIndex ? 16 : 6, height: 6)
                }
            }

            SATCardButton(title: "Next tip", tint: .kAmber, onFill: true) {
                withAnimation(KAnimation.quick) {
                    tipIndex = (tipIndex + 1) % Self.tips.count
                }
            }
        }
    }

    private var wordOfDayCard: some View {
        let word = Self.vocab[vocabIndex]
        return SATGradientCard(title: "Word of the day",
                               subtitle: "\(vocabIndex + 1) of \(Self.vocab.count)",
                               systemImage: "character.book.closed.fill",
                               tint: .kBlue) {
            Text(word.word)
                .font(.jakarta(34, relativeTo: .largeTitle).weight(.bold))
                .foregroundStyle(Color.kTextPrimary)

            Text(word.partOfSpeech)
                .font(.kSubheadline.italic())
                .foregroundStyle(Color.kTextTertiary)

            if vocabRevealed {
                Text(word.definition)
                    .font(.kSubheadline)
                    .foregroundStyle(Color.kTextSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 4)
                    .transition(.opacity)
            } else {
                Button {
                    withAnimation(KAnimation.quick) { vocabRevealed = true }
                } label: {
                    HStack(spacing: 6) {
                        Text("Tap to reveal definition")
                        Image(systemName: "arrow.right")
                    }
                    .font(.kSubheadline.weight(.semibold))
                    .foregroundStyle(Color.kBlue)
                }
                .buttonStyle(KPressStyle())
                .padding(.top, 4)
            }

            HStack(spacing: Spacing.sm) {
                Button { stepVocab(-1) } label: {
                    vocabNavLabel("Prev", systemImage: "arrow.left", leading: true)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)

                Button { stepVocab(1) } label: {
                    vocabNavLabel("Next", systemImage: "arrow.right", leading: false)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
            }
            .padding(.top, Spacing.xs)
        }
    }

    private func vocabNavLabel(_ title: String, systemImage: String, leading: Bool) -> some View {
        HStack(spacing: 6) {
            if leading { Image(systemName: systemImage) }
            Text(title)
            if !leading { Image(systemName: systemImage) }
        }
        .font(.kCaption.weight(.bold))
        .foregroundStyle(Color.kTextPrimary)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Color.kBorder, lineWidth: 1)
        )
    }

    private func stepVocab(_ delta: Int) {
        withAnimation(KAnimation.quick) {
            let count = Self.vocab.count
            vocabIndex = (vocabIndex + delta + count) % count
            vocabRevealed = false
        }
    }

    // MARK: - Section header

    private func sectionHeader(_ title: String, systemImage: String, tint: Color) -> some View {
        HStack(spacing: 8) {
            Image(systemName: systemImage)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(tint)
            Text(title)
                .font(.kHeadline)
                .foregroundStyle(Color.kTextPrimary)
        }
    }

    // MARK: - Derived values

    private var greeting: String {
        switch Calendar.current.component(.hour, from: now) {
        case ..<12: return "Good morning"
        case ..<18: return "Good afternoon"
        default:    return "Good evening"
        }
    }

    private var displayName: String {
        let user = authManager.currentUser
        let parts = [user?.firstName, user?.lastName]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
        return parts.isEmpty ? "there" : parts.joined(separator: " ")
    }

    private var dailyQuote: Quote {
        let day = Calendar.current.ordinality(of: .day, in: .year, for: now) ?? 0
        return Self.quotes[day % Self.quotes.count]
    }

    /// The user's own planned test date (from onboarding) when set and still
    /// upcoming; otherwise the next official SAT date. If every announced date
    /// has passed, falls back to `now` so the countdown reads zeros instead of
    /// pointing at a test that already happened.
    private var examDate: Date {
        if let ts = profile?.testDate,
           let chosen = Self.parseTimestamp(ts), chosen > now {
            return chosen
        }
        return SATExamDates.next ?? now
    }

    private var countdown: (days: Int, hours: Int, minutes: Int, seconds: Int) {
        let diff = max(0, Int(examDate.timeIntervalSince(now)))
        return (diff / 86_400, (diff % 86_400) / 3600, (diff % 3600) / 60, diff % 60)
    }

    private var hasGoals: Bool {
        profile?.englishGoal != nil || profile?.mathGoal != nil
    }

    private func scoreFraction(current: Int?, goal: Int?) -> Double {
        if let current, let goal, goal > 200 {
            return max(0, min(1, Double(current - 200) / Double(goal - 200)))
        }
        if let current { return max(0, min(1, Double(current - 200) / 600.0)) }
        return 0
    }

    private var focusTitle: String {
        guard let w = topWeakness, w.attempts > 0 else { return "Start practicing" }
        return w.skillName
    }

    private var focusSubtitle: String {
        guard let w = topWeakness, w.attempts > 0 else {
            return "Answer a few questions to see your weaknesses"
        }
        let pct = Int((w.accuracy * 100).rounded())
        return "\(pct)% accuracy in \(w.domain). Let's turn that around."
    }

    private var focusPlan: PracticePlan {
        if let w = topWeakness, !w.skillCd.isEmpty {
            return PracticePlan(skills: [w.skillCd], limit: 10, random: true)
        }
        return PracticePlan(limit: 10, random: true)
    }

    // MARK: - Load

    private func load() async {
        let service = SATAnalyticsService.shared
        async let totalsTask = service.getTotals()
        async let profileTask = service.getProfile()
        async let bookmarksTask = service.getBookmarks()
        async let missedTask = service.getMissedBySection()
        async let weaknessTask = service.suggestSkills(top: 1)
        async let attemptsTask = service.getRecentAttempts(limit: 100)

        totals = (try? await totalsTask) ?? SATTotals()
        profile = try? await profileTask
        savedIds = ((try? await bookmarksTask) ?? []).map(\.questionId)
        let missed = (try? await missedTask) ?? (english: [], math: [])
        missedIds = missed.english + missed.math
        topWeakness = (try? await weaknessTask)?.first

        let attempts = (try? await attemptsTask) ?? []
        let todays = attempts.filter { att in
            guard let date = Self.parseTimestamp(att.ts) else { return false }
            return Calendar.current.isDateInToday(date)
        }
        todayCount = todays.count
        todayXP = todays.filter { $0.xp > 0 }.reduce(0) { $0 + $1.xp }
    }

    private static func parseTimestamp(_ value: String) -> Date? {
        ISO8601DateFormatter.satShared.date(from: value) ?? ISO8601DateFormatter().date(from: value)
    }

    // MARK: - Static content

    private static let quotes: [Quote] = [
        Quote(text: "Is it better to cook, or to get cooked?", author: "Korah, 2026"),
        Quote(text: "Small steps every day add up to big score gains.", author: "Korah, 2026"),
        Quote(text: "The expert in anything was once a beginner.", author: "Korah, 2026"),
        Quote(text: "Discipline is choosing what you want most over what you want now.", author: "Korah, 2026"),
    ]

    private static let tips: [StudyTip] = [
        StudyTip(category: "Reading strategy", icon: "text.book.closed.fill",
                 body: "Read the question before the passage. Know exactly what you're looking for before you start reading."),
        StudyTip(category: "Math strategy", icon: "function",
                 body: "When the algebra gets messy, plug in the answer choices. Working backwards is often faster than solving."),
        StudyTip(category: "Grammar rule", icon: "textformat.abc",
                 body: "Shorter is usually better. When a sentence is clear and concise, it's often the correct answer."),
        StudyTip(category: "Time management", icon: "clock.fill",
                 body: "Never leave a question blank. There's no penalty for guessing, so always fill in an answer."),
        StudyTip(category: "Vocab in context", icon: "character.book.closed.fill",
                 body: "Predict the meaning of a hard word from the sentence before you ever look at the choices."),
    ]

    private static let vocab: [VocabWord] = [
        VocabWord(word: "Pragmatic", partOfSpeech: "adjective",
                  definition: "Dealing with things sensibly and realistically in a practical rather than idealistic way."),
        VocabWord(word: "Ephemeral", partOfSpeech: "adjective",
                  definition: "Lasting for a very short time; fleeting."),
        VocabWord(word: "Ubiquitous", partOfSpeech: "adjective",
                  definition: "Present, appearing, or found everywhere."),
        VocabWord(word: "Candor", partOfSpeech: "noun",
                  definition: "The quality of being open, honest, and sincere in expression; frankness."),
        VocabWord(word: "Meticulous", partOfSpeech: "adjective",
                  definition: "Showing great attention to detail; very careful and precise."),
        VocabWord(word: "Ambivalent", partOfSpeech: "adjective",
                  definition: "Having mixed, contradictory, or uncertain feelings about something."),
    ]
}

// MARK: - Supporting types

/// A destination on the Home navigation stack.
enum HomeDestination: Hashable {
    case bank
    case rush
    case practice(PracticePlan)
    case planSetup
    case plan
}

/// Value-type description of a practice session, safe to store in NavigationPath.
struct PracticePlan: Hashable {
    var questionIds: [String] = []
    var skills: [String] = []
    var limit: Int? = nil
    var random: Bool = false

    var query: SATQuery {
        SATQuery(skills: Set(skills), limit: limit, random: random, questionIds: questionIds)
    }
}

private struct Quote {
    let text: String
    let author: String
}

private struct StudyTip {
    let category: String
    let icon: String
    let body: String
}

private struct VocabWord {
    let word: String
    let partOfSpeech: String
    let definition: String
}

// MARK: - Score progress bar

private struct ScoreBar: View {
    let fraction: Double
    let tint: Color

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.kSurfaceElevated)
                Capsule()
                    .fill(tint)
                    .frame(width: geo.size.width * min(1, max(0, fraction)))
            }
        }
        .frame(height: 8)
    }
}

// MARK: - Home palette

private extension SATHomeView {
    /// Tone owned by the study planner card.
    static let planTone = Color.kTeal
}
