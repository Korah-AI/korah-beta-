import SwiftUI

// MARK: - Main tab shell (SAT-first)
// Replaces the old HomePageView TabView. Tabs: SAT (default) · Practice ·
// Ask Korah · Analytics · Profile. The Question Bank is reached from within
// SAT/Practice rather than its own tab. The progress dashboard lives on the
// Analytics tab; Profile keeps goals + account settings. The Tasks/To-Do and
// Focus Timer surfaces are deferred from v1 navigation — see
// BETA_V1_DEFERRED.md.

struct MainTabView: View {
    @State private var selectedTab: Tab = .sat

    enum Tab: Hashable {
        case sat, practice, analytics, chat, profile
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            SATHomeView(onOpenProfile: { selectedTab = .profile },
                        onOpenChat: { selectedTab = .chat })
                .tabItem { Label { Text("Home") } icon: { tabIcon("graduationcap.fill", .kBlue) } }
                .tag(Tab.sat)

            SATPracticeView()
                .tabItem { Label { Text("Practice") } icon: { tabIcon("bolt.fill", .kOrange) } }
                .tag(Tab.practice)

            ChatView()
                .tabItem { Label { Text("Ask Korah") } icon: { tabIcon("bubble.left.and.bubble.right.fill", .kTeal) } }
                .tag(Tab.chat)

            SATAnalyticsView()
                .tabItem { Label { Text("Analytics") } icon: { tabIcon("chart.bar.fill", .kPink) } }
                .tag(Tab.analytics)

            ProfileView()
                .tabItem { Label { Text("Profile") } icon: { tabIcon("person.crop.circle.fill", .kGreen) } }
                .tag(Tab.profile)
        }
        // NOTE: Label colours are set via the UITabBar appearance proxy in
        // KorahApp.init(). Do NOT add `.tint()` here: a SwiftUI `.tint()` on
        // the TabView overrides the appearance proxy and only takes effect
        // after a view rebuild (backgrounding/foregrounding), which is the
        // exact cold-launch bug where the tab bar shows untinted on first open.
    }

    /// Each tab owns a tone, like the destinations in the web sidebar. The
    /// icon is rendered in its tone in every state (`.alwaysOriginal` keeps
    /// the tab bar from recolouring it); the label carries the selection.
    private func tabIcon(_ systemName: String, _ tone: Color) -> Image {
        let image = UIImage(systemName: systemName)?
            .withTintColor(UIColor(tone), renderingMode: .alwaysOriginal)
        return Image(uiImage: image ?? UIImage())
    }
}

#Preview {
    MainTabView()
        .environment(AuthManager.shared)
        .environment(FirestoreStudyService.shared)
        .environment(FirestoreConversationService.shared)
}
