import SliceAnalytics
import SlicePurchases
import SwiftData
import SwiftUI

enum Tab: Hashable { case today, plan, board, me }

/// Four tabs (Today, Plan, Board, Me) after onboarding. Paywalls and the analytics question sit on top.
struct RootView: View {
    @State private var paywalls = PaywallService.shared
    @State private var consent = ConsentPrompt.shared
    @State private var tab: Tab = .today
    @AppStorage("onboarded") private var onboarded = false
    @Query private var profiles: [Profile]
    @Environment(\.modelContext) private var context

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
        .sheet(item: $paywalls.nativePaywall) { request in
            Pro.paywall(request).onDisappear { request.onClose() }
        }
        .alert("Help improve Velvet Era?", isPresented: $consent.isShowing) {
            Button("Allow") { AppAnalytics.shared.setConsent(true) }
            Button("Don't Allow", role: .cancel) { AppAnalytics.shared.setConsent(false) }
        } message: {
            Text("Anonymous usage numbers and crash reports. Never your answers, photos or plan.")
        }
        .task {
            try? await Task.sleep(for: .seconds(2))
            if onboarded { ConsentPrompt.shared.askIfNeeded() }
        }
    }
}
