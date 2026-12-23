import SwiftUI
import UIKit

/// Home Screen quick actions (1.2): long-press the app icon for "Today's list" or "Add a task".
/// Set in code (not Info.plist) so "Add a task" only shows for Pro, since her own tasks are Pro.
enum QuickAction: String, Sendable {
    case today = "com.sliceoflife.velvetera.today"
    case addTask = "com.sliceoflife.velvetera.addtask"
}

@MainActor @Observable
final class QuickActions {
    static let shared = QuickActions()

    /// The action she picked, waiting for RootView (switch to Today) and TodayView (focus the add field).
    var pending: QuickAction?

    @discardableResult
    func handle(_ item: UIApplicationShortcutItem) -> Bool {
        guard let action = QuickAction(rawValue: item.type) else { return false }
        pending = action
        return true
    }

    /// Called when the app becomes active or goes to the background, so the menu matches her plan.
    static func install(onboarded: Bool, isPro: Bool) {
        guard onboarded else {
            UIApplication.shared.shortcutItems = []
            return
        }
        var items = [
            UIApplicationShortcutItem(type: QuickAction.today.rawValue, localizedTitle: String(localized: "Today's list"),
                                      localizedSubtitle: nil, icon: UIApplicationShortcutIcon(systemImageName: "checklist")),
        ]
        if isPro {
            items.append(UIApplicationShortcutItem(type: QuickAction.addTask.rawValue, localizedTitle: String(localized: "Add a task"),
                                                   localizedSubtitle: nil, icon: UIApplicationShortcutIcon(systemImageName: "plus.circle")))
        }
        UIApplication.shared.shortcutItems = items
    }
}

/// Catches a quick action that launches the app, and hands later ones to the scene delegate.
@MainActor
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, configurationForConnecting session: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        if let item = options.shortcutItem { QuickActions.shared.handle(item) }
        let config = UISceneConfiguration(name: nil, sessionRole: session.role)
        config.delegateClass = QuickActionSceneDelegate.self
        return config
    }
}

/// A quick action while the app is already running.
@MainActor
final class QuickActionSceneDelegate: NSObject, UIWindowSceneDelegate {
    func windowScene(_ windowScene: UIWindowScene, performActionFor shortcutItem: UIApplicationShortcutItem) async -> Bool {
        QuickActions.shared.handle(shortcutItem)
    }
}
