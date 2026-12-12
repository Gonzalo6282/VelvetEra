import Foundation
import UserNotifications

/// Local notifications only. Permission is asked when she turns the reminder on (onboarding step 8).
enum Reminders {
    static let dailyID = "velvet.daily"

    /// Lets reminders show as a banner while the app is open (iOS hides them otherwise).
    static func showWhileOpen() {
        UNUserNotificationCenter.current().delegate = ForegroundBanner.shared
    }

    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    static func scheduleDaily(hour: Int, minute: Int, name: String) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [dailyID])
        let content = UNMutableNotificationContent()
        content.title = name.isEmpty ? String(localized: "Your list for today is ready")
                                     : String(localized: "\(name), your list for today is ready")
        content.body = String(localized: "A few small things for the woman you're becoming.")
        let trigger = UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: hour, minute: minute), repeats: true)
        center.add(UNNotificationRequest(identifier: dailyID, content: content, trigger: trigger))
    }

    static func cancelDaily() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [dailyID])
    }

    /// 36 hours before the trial ends (Apple needs cancellations at least 24 hours before renewal).
    static func scheduleTrialReminder(days: Int) {
        let content = UNMutableNotificationContent()
        content.title = String(localized: "Your Velvet Era trial ends tomorrow")
        content.body = String(localized: "Nothing to do if you're staying. To cancel, go to Settings › Apple Account › Subscriptions.")
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: (Double(days) * 24 - 36) * 3_600, repeats: false)
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "velvet.trialReminder", content: content, trigger: trigger))
    }
}

/// Shows Velvet Era's own reminders as a banner when they arrive with the app open.
final class ForegroundBanner: NSObject, UNUserNotificationCenterDelegate, Sendable {
    static let shared = ForegroundBanner()

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification)
        async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }
}
