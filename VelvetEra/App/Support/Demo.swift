import Foundation
import SwiftData
import SwiftUI
import UIKit
import VelvetKit

/// Which screen to open for App Store screenshots. Always off in App Store builds: only the test build
/// (VE_TEST_FLAGS=VETEST) sets it, from `-veDemo <screen>`.
enum Demo {
    nonisolated(unsafe) static var screen: String?
    static var isOn: Bool { screen != nil }

    private static let onboardingSteps = ["welcome": 0, "about": 1, "audit": 2, "result": 3, "era": 4, "skin": 5]
    static var isOnboarding: Bool { onboardingSteps[screen ?? ""] != nil }
    static var onboardingStep: Int { onboardingSteps[screen ?? ""] ?? 0 }

    static var tab: Tab {
        switch screen {
        case "plan"?: .plan
        case "board"?: .board
        case "me"?: .me
        default: .today
        }
    }

    // Maya's answers: her three lowest areas (money, health, mindset) become the focus.
    static let eraID = "soft_life"
    static let scores: [LifeArea: Int] = [.appearance: 6, .health: 4, .career: 7, .finances: 3,
                                          .relationships: 8, .mindset: 5, .lifestyle: 6]
}

#if VETEST
/// App Store screenshots: fills an empty install with Maya's plan, then opens one screen.
/// Screens: welcome, about, audit, result, era, skin, today, plan, board, me, closet, capsule, eracard, widgets, paywall.
/// Photos come from Documents/demo-photos (copied in by Tools/screenshots/shoot.sh).
@MainActor
enum VelvetDemo {
    static func run(context: ModelContext) {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-veDemo"), i + 1 < args.count else { return }
        Demo.screen = args[i + 1]
        let defaults = UserDefaults.standard
        defaults.set(!Demo.isOnboarding, forKey: "onboarded")
        defaults.set(false, forKey: "analyticsEnabled")
        defaults.set(Date.now.timeIntervalSince1970, forKey: "lastStreakOffer")
        if ((try? context.fetchCount(FetchDescriptor<Profile>())) ?? 0) == 0, !Demo.isOnboarding { seed(context) }
    }

    private static func photo(_ name: String) -> Data? {
        let dir = URL.documentsDirectory.appending(path: "demo-photos")
        guard let data = try? Data(contentsOf: dir.appending(path: name + ".jpg")) else { return nil }
        return ClosetResetView.shrink(data)
    }

    private static func seed(_ context: ModelContext) {
        let now = Date.now
        let p = Profile()
        p.name = "Maya"
        p.ageRange = "25-34"
        p.scores = Demo.scores
        p.eraID = Demo.eraID
        p.skinRaw = SkinType.combination.rawValue
        p.routineRaw = RoutineLevel.basic.rawValue
        p.timeRaw = DailyTime.fifteen.rawValue
        p.startedAt = now
        p.keepCount = 34
        p.donateCount = 21
        p.sellCount = 6
        context.insert(p)

        // Today: 3 ticked, plus 11 days before it for a 12-day streak.
        let quarter = p.calendar.current(on: now)
        let tasks = DailyPlan.tasks(for: p.inputs, quarter: quarter, dayIndex: DailyPlan.dayIndex(for: now))
        for task in tasks.prefix(3) { context.insert(DoneTask(dayKey: DailyPlan.dayKey(now), taskID: task.id)) }
        for back in 1...11 {
            let day = Calendar.current.date(byAdding: .day, value: -back, to: now) ?? now
            context.insert(DoneTask(dayKey: DailyPlan.dayKey(day), taskID: "demo"))
        }
        context.insert(CustomTask(title: "Book a Saturday pilates class", dayKey: DailyPlan.dayKey(now)))

        // Vision board.
        let board: [(BoardSection, String)] = [(.style, "board-style"), (.wellness, "board-wellness"), (.career, "board-career"),
                                               (.social, "board-social"), (.home, "board-home")]
        for (section, file) in board { context.insert(BoardPhoto(section: section, photo: photo(file))) }

        // Her 12 favourite pieces.
        let pieces: [(String, ClosetCategory, String)] = [
            ("Rust knit", .top, "rust-knit"), ("Cream linen shirt", .top, "linen-shirt"), ("Black cami", .top, "black-cami"),
            ("Knit trio", .top, "knit-trio"), ("Blue jeans", .bottom, "blue-jeans"), ("Black jeans", .bottom, "black-jeans"),
            ("Mauve trousers", .bottom, "mauve-trousers"), ("White sundress", .dress, "white-dress"),
            ("Camel coat", .outerwear, "camel-coat"), ("Black slingbacks", .shoes, "slingbacks"),
            ("Silver heels", .shoes, "silver-heels"), ("Tan bag", .accessory, "tan-bag"),
        ]
        var items: [ClosetItem] = []
        for (i, (name, category, file)) in pieces.enumerated() {
            let item = ClosetItem(name: name, category: category, photo: photo(file))
            item.createdAt = now.addingTimeInterval(Double(i))
            items.append(item)
            context.insert(item)
        }
        for outfit in CapsuleBuilder.outfits(from: items.map(\.piece)).prefix(4) {
            context.insert(OutfitChoice(outfitID: outfit.id, kept: true))
        }
        try? context.save()
    }
}
#endif

/// The era card on its own (screenshot of the shareable card).
struct EraCardPreview: View {
    let profile: Profile

    var body: some View {
        GeometryReader { geo in
            let scale = min((geo.size.width - 48) / 1080, (geo.size.height - 48) / 1920)
            EraCard(profile: profile)
                .frame(width: 1080, height: 1920)
                .clipShape(RoundedRectangle(cornerRadius: 60))
                .scaleEffect(scale)
                .frame(width: geo.size.width, height: geo.size.height)
        }
        .background(VelvetColor.bg.ignoresSafeArea())
    }
}
