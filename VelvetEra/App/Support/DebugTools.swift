#if DEBUG
import SliceRating
import SliceUI
import SwiftUI
import UserNotifications

/// Me › Testing: only in Debug builds (run from Xcode), never in TestFlight or the App Store.
struct DebugTestSection: View {
    @State private var status = ""
    @State private var ratingInfo = ""

    var body: some View {
        GroupedSection(header: "Testing (debug only)") {
            button("bell", "Test daily reminder in 5 s") { await sendTest(daily: true) }
            RowDivider()
            button("clock.badge.exclamationmark", "Test trial reminder in 5 s") { await sendTest(daily: false) }
            RowDivider()
            button("star", "Show rating pop-up now") { RatingPrompt.requestReview(); status = "Rating pop-up requested." }
            RowDivider()
            button("sparkles", "Record a finished day") { Pro.happyMoment("dayComplete"); refresh() }
            RowDivider()
            button("arrow.counterclockwise", "Reset rating schedule") { resetRating(); refresh() }
            RowDivider()
            button("sparkles.rectangle.stack", "Show new-year era card on Today") {
                UserDefaults.standard.set(false, forKey: "newYearCardSeen")
                UserDefaults.standard.set(true, forKey: "debugNewYearCard")
                status = "Open Today: the new-year card is there until you open or close it."
            }
            VStack(alignment: .leading, spacing: 4) {
                if !status.isEmpty { Text(status) }
                Text(ratingInfo)
            }
            .font(.caption).foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16).padding(.vertical, 10)
        }
        .onAppear(perform: refresh)
    }

    private func button(_ icon: String, _ title: String, action: @escaping @MainActor () async -> Void) -> some View {
        Button { Task { await action() } } label: { Row(icon: icon, verbatim: title) }
            .buttonStyle(.plain)
    }

    private func sendTest(daily: Bool) async {
        guard await Reminders.requestPermission() else {
            status = "Notifications are off. Turn them on in Settings › Velvet Era."
            return
        }
        let content = UNMutableNotificationContent()
        content.title = daily ? String(localized: "Maya, your list for today is ready")
                              : String(localized: "Your free trial ends tomorrow")
        content.body = daily ? String(localized: "A few small things for the woman you're becoming.")
                             : String(localized: "We hope you're loving your Velvet Era ✨")
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)
        try? await UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: "velvet.debugTest", content: content, trigger: trigger))
        status = "Sent. It shows in 5 seconds, in the app or on the Lock Screen."
    }

    private func refresh() {
        let r = Pro.rating
        let moments = ["dayComplete", "eraCardShared", "capsuleDone"]
            .map { "\($0) \(r.count(of: .init($0)))" }.joined(separator: ", ")
        ratingInfo = "Rating asks so far: \(r.askCount) of \(r.steps.count). Moments: \(moments)."
    }

    private func resetRating() {
        let r = Pro.rating
        r.askCount = 0
        r.defaults.removeObject(forKey: r.keyPrefix + "LastDate")
        r.defaults.removeObject(forKey: r.keyPrefix + "LastVersion")
        for id in ["dayComplete", "eraCardShared", "capsuleDone"] { r.setCount(0, of: .init(id)) }
        status = "Rating schedule reset."
    }
}
#endif
