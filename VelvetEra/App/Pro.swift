import Foundation
import SliceAnalytics
import SlicePurchases
import SliceRating
import SliceUI
import SwiftUI
import UserNotifications

/// Keys from App/Secrets.plist, copied from the private VelvetEra-docs repo and never committed.
/// Without it, purchases use StoreKit directly and the app's own paywall shows.
enum Keys {
    private static let values: [String: String] = {
        guard let url = Bundle.main.url(forResource: "Secrets", withExtension: "plist"),
              let dict = NSDictionary(contentsOf: url) as? [String: String] else { return [:] }
        return dict
    }()

    static func value(_ name: String, prefix: String) -> String? {
        guard let v = values[name]?.trimmingCharacters(in: .whitespaces), v.hasPrefix(prefix) else { return nil }
        return v
    }
}

/// Superwall placements (build doc › Paywall and pricing). Names must match the Superwall dashboard.
enum Placement: String, PaywallPlacementType {
    /// End of onboarding, after "building your plan" (the build doc's `plan_ready`; named per RELEASE.md rule 5).
    case onboardingEnd = "onboarding_end"
    /// Tapping a quarter or the closet before subscribing.
    case quarterLocked = "quarter_locked"
    /// Free mode: opening tasks past the first 3, or adding her own.
    case taskLimit = "task_limit"
    /// After a 7-day streak, at most once a week.
    case streak7 = "streak_7"
    case settingsUpgrade = "settings_upgrade"
}

/// Analytics events.
enum Event: String, AnalyticsEventType {
    case onboardingStep = "onboarding_step"
    case auditDone = "audit_done"
    case eraPicked = "era_picked"
    case taskDone = "task_done"
    case dayComplete = "day_complete"
    case customTaskAdded = "custom_task_added"
    case paywallShown = "paywall_shown"
    case purchase
    case eraCardShared = "era_card_shared"
    case closetPieceAdded = "closet_piece_added"
    case outfitKept = "outfit_kept"
    /// 1.2: she opened the era picker from the new-year card on Today.
    case newYearEraOpened = "new_year_era_opened"
    /// 1.2: a Home Screen quick action ("today" or "add_task").
    case quickAction = "quick_action"
    /// The App Store returned no products: nobody can buy (RELEASE.md). Must stay at zero.
    case productsMissing = "products_missing"
}

extension AppAnalytics {
    func log(_ e: Event, _ p: [String: Any] = [:]) { log(e as any AnalyticsEventType, p) }
}

extension PaywallService {
    func gate(_ p: Placement, onFinished: (() -> Void)? = nil, feature: @escaping () -> Void) {
        gate(p as any PaywallPlacementType, params: [:], onFinished: onFinished, feature: feature)
    }
}

enum AppLinks {
    /// Filled in once the App Store record exists.
    static let appStoreID = "6845735809"
    static let appStore = URL(string: "https://apps.apple.com/app/id\(appStoreID)")!
    static let terms = URL(string: "https://slice-of-life.uk/velvet-era/terms/")!
    static let privacy = URL(string: "https://slice-of-life.uk/velvet-era/privacy/")!
    static let supportEmail = "support@slice-of-life.uk"
}

@MainActor
enum Pro {
    static let yearlyID = "com.sliceoflife.velvetera.pro.yearly"
    static let weeklyID = "com.sliceoflife.velvetera.pro.weekly"

    static let app = AppIdentity(
        name: "Velvet Era", company: "Slice of Life Ltd", appStoreID: AppLinks.appStoreID,
        supportEmail: AppLinks.supportEmail, privacyURL: AppLinks.privacy, termsURL: AppLinks.terms)

    static var isActive: Bool { PurchaseManager.shared.isPremium }

    /// `-premium` unlocks Pro for testing and screenshots, never in App Store builds.
    private static var forcePremium: Bool {
        #if DEBUG || VETEST
        ProcessInfo.processInfo.arguments.contains("-premium")
        #else
        false
        #endif
    }

    /// Launch order: analytics, purchases, paywalls (SlicePurchases README).
    static func configure() {
        AppAnalytics.shared.configure(AnalyticsConfig(consentKey: "analyticsEnabled", consentPolicy: .askInEuropeOnly))
        PurchaseManager.shared.configure(PurchaseConfig(
            revenueCatAPIKey: Keys.value("RevenueCatAPIKey", prefix: "appl_"),
            entitlement: "pro",
            productIDs: [yearlyID, weeklyID],
            forcePremium: forcePremium
        ))
        PaywallService.shared.onPaywallShown = { placement, paywallID in
            AppAnalytics.shared.log(.paywallShown, ["placement": placement, "paywall_id": paywallID])
        }
        PaywallService.shared.configure(superwallAPIKey: Keys.value("SuperwallAPIKey", prefix: "pk_"))
        PurchaseManager.shared.setFirebaseAppInstanceID(AppAnalytics.shared.appInstanceID)
        Task { await checkProducts() }
    }

    private static func checkProducts() async {
        let purchases = PurchaseManager.shared
        await purchases.loadPlans()
        if purchases.plans.isEmpty {
            try? await Task.sleep(for: .seconds(20))
            await purchases.loadPlans()
        }
        if purchases.plans.isEmpty { AppAnalytics.shared.log(.productsMissing) }
    }

    // MARK: Paywall

    static func content(for placement: Placement?) -> PaywallContent {
        let benefits = [
            String(localized: "Your full year plan, a new quarter every 3 months"),
            String(localized: "Your whole daily list, built from your audit and era"),
            String(localized: "Skincare and make-up routines for your skin"),
            String(localized: "Closet reset and a 30-outfit era capsule"),
            String(localized: "Add your own tasks, streaks and reminders"),
        ]
        let headline: String
        let subtitle: LocalizedStringKey
        switch placement {
        case .quarterLocked?:
            headline = String(localized: "Unlock your year plan")
            subtitle = "Each quarter opens on schedule: **Q1 now**, Q2 on 1 April."
        case .taskLimit?:
            headline = String(localized: "Unlock your full day")
            subtitle = "Free shows 3 tasks a day. **Pro** gives you the whole list and your own tasks."
        case .streak7?:
            headline = String(localized: "7 days in a row")
            subtitle = "You're doing it. Keep the momentum with your **full plan**."
        case .onboardingEnd?, .settingsUpgrade?, nil:
            headline = String(localized: "Your plan is ready")
            subtitle = "Start with **Q1: Reset & routines**. Cancel anytime."
        }
        return PaywallContent(
            headline: headline, subtitle: subtitle, benefits: benefits,
            headerBackground: VelvetColor.blush, headerForeground: VelvetColor.ink,
            showsTrialTimeline: true, trialReminder: true,
            closeButtonDelay: .seconds(2),
            termsURL: app.termsURL, privacyURL: app.privacyURL)
    }

    /// The app's own paywall (shown when Superwall isn't set up or has no campaign).
    static func paywall(_ request: PaywallService.NativePaywallRequest) -> some View {
        let purchases = PurchaseManager.shared
        let unlock = request.onUnlock
        return PaywallTemplate(
            content: content(for: request.placement as? Placement),
            plans: { purchases.plans.map(\.paywallInfo) },
            loadPlans: { await purchases.loadPlans() },
            buy: { await buy($0) },
            restore: { await purchases.restore() },
            onUnlock: { unlock() })
    }

    private static func buy(_ info: PaywallPlanInfo) async -> PaywallOutcome {
        let purchases = PurchaseManager.shared
        guard let plan = purchases.plans.first(where: { $0.id == info.id }) else { return .failed }
        let trialDays = plan.trialDays ?? 0
        if trialDays > 0 {
            _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
        }
        let outcome = await purchases.purchase(plan)
        if case .purchased = outcome {
            AppAnalytics.shared.log(.purchase, ["plan": plan.id, "trial": trialDays > 0])
            if trialDays >= 2 { Reminders.scheduleTrialReminder(days: trialDays) }
        }
        return switch outcome {
        case .purchased: .purchased
        case .cancelled: .cancelled
        case .pending: .pending
        case .failed: .failed
        }
    }

    // MARK: Rating

    /// Apple's rating pop-up at three happy moments in three places, at most once per app version
    /// (SliceRating), and iOS shows it at most 3 times a year:
    /// 1. Today: the 3rd day she ticks off her whole list.
    /// 2. Vision board: she shares her era card (at least 14 days after ask 1).
    /// 3. Plan › Closet: she finishes choosing her era capsule outfits (at least 30 days after ask 2).
    static let rating = RatingPrompt(steps: [
        RatingStep(after: .init("dayComplete"), count: 3),
        RatingStep(after: .init("eraCardShared"), daysSinceLastAsk: 14),
        RatingStep(after: .init("capsuleDone"), daysSinceLastAsk: 30),
    ], keyPrefix: "velvetRating")

    static func happyMoment(_ id: String) {
        guard PaywallService.shared.nativePaywall == nil else { return }
        rating.ask(after: .init(id))
    }
}
