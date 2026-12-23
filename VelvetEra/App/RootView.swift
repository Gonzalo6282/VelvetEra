import SliceAnalytics
import SlicePurchases
import SwiftData
import SwiftUI

enum Tab: Hashable { case today, plan, board, me }

/// Four tabs (Today, Plan, Board, Me) after onboarding. Paywalls and the analytics question sit on top.
struct RootView: View {
    @State private var paywalls = PaywallService.shared
    @State private var consent = ConsentPrompt.shared
    @State private var quick = QuickActions.shared
    @State private var tab: Tab = Demo.tab
    @State private var demoCloset = false
    @State private var demoCapsule = false
    @State private var demoEraCard = false
    @State private var demoWidgets = false
    @State private var demoWidgetGuide = false
    @AppStorage("onboarded") private var onboarded = false
    @Query private var profiles: [Profile]
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase

    private var profile: Profile? { profiles.first }

    var body: some View {
        Group {
            if let profile, onboarded {
                TabView(selection: $tab) {
                    NavigationStack { TodayView(profile: profile) }
                        .tabItem { Label("Today", systemImage: "checkmark.square") }.tag(Tab.today)
                    NavigationStack { PlanView(profile: profile) }
                        .tabItem { Label("Plan", systemImage: "calendar") }.tag(Tab.plan)
                    NavigationStack { BoardView(profile: profile) }
                        .tabItem { Label("Board", systemImage: "square.grid.2x2") }.tag(Tab.board)
                    NavigationStack { MeView(profile: profile) }
                        .tabItem { Label("Me", systemImage: "person.crop.circle") }.tag(Tab.me)
                }
            } else {
                OnboardingView { onboarded = true }
            }
        }
        .background(VelvetColor.bg)
        // Widgets: save ticks made on them when the app opens, and hand them fresh data when it closes.
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active:
                WidgetSync.refresh(context)
                QuickActions.install(onboarded: onboarded, isPro: Pro.isActive)
            case .background:
                WidgetSync.publish(context)
                QuickActions.install(onboarded: onboarded, isPro: Pro.isActive)
            default: break
            }
        }
        // Quick actions: both open Today; TodayView takes "Add a task" from there.
        .onChange(of: quick.pending) { _, action in openQuickAction(action) }
        .onAppear { openQuickAction(quick.pending) }
        .task { WidgetSync.refresh(context) }
        .onChange(of: onboarded) { _, done in if done { WidgetSync.publish(context) } }
        .sheet(item: $paywalls.nativePaywall) { request in
            Pro.paywall(request).onDisappear { request.onClose() }
                .presentationSizing(.page)
        }
        .alert("Help improve Velvet Era?", isPresented: $consent.isShowing) {
            Button("Allow") { AppAnalytics.shared.setConsent(true) }
            Button("Don't Allow", role: .cancel) { AppAnalytics.shared.setConsent(false) }
        } message: {
            Text("Anonymous usage numbers and crash reports. Never your answers, photos or plan.")
        }
        .fullScreenCover(isPresented: $demoCloset) { if let profile { NavigationStack { ClosetResetView(profile: profile) } } }
        .fullScreenCover(isPresented: $demoCapsule) { if let profile { NavigationStack { CapsuleView(profile: profile) } } }
        .fullScreenCover(isPresented: $demoEraCard) { if let profile { EraCardPreview(profile: profile) } }
        .fullScreenCover(isPresented: $demoWidgets) { WidgetShowcase() }
        .fullScreenCover(isPresented: $demoWidgetGuide) { NavigationStack { WidgetGuideView() } }
        .task {
            if Demo.isOn { await openDemoScreen(); return }
            try? await Task.sleep(for: .seconds(2))
            if onboarded { ConsentPrompt.shared.askIfNeeded() }
        }
    }

    private func openQuickAction(_ action: QuickAction?) {
        guard let action, onboarded else { return }
        tab = .today
        if action == .today {
            quick.pending = nil
            AppAnalytics.shared.log(.quickAction, ["action": "today"])
        }
    }

    /// App Store screenshots only (Demo is never on in App Store builds).
    private func openDemoScreen() async {
        try? await Task.sleep(for: .seconds(1))
        switch Demo.screen {
        case "closet"?: demoCloset = true
        case "capsule"?: demoCapsule = true
        case "eracard"?: demoEraCard = true
        case "widgets"?: demoWidgets = true
        case "widgetguide"?: demoWidgetGuide = true
        case "paywall"?: PaywallService.shared.gate(.settingsUpgrade) {}
        default: break
        }
    }
}
