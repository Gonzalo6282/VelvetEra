import Foundation

/// A task on today's list: a library card, the day's skincare, or one she added herself.
public struct DayTask: Identifiable, Sendable, Hashable {
    public let id: String
    public let title: String
    public let tag: String
    public let isCustom: Bool

    public init(id: String, title: String, tag: String, isCustom: Bool = false) {
        self.id = id
        self.title = title
        self.tag = tag
        self.isCustom = isCustom
    }
}

public enum DailyPlan {
    /// Number of tasks a free user sees each day (build doc › Features: "3 tasks free").
    public static let freeTaskCount = 3

    /// Today's list. The same inputs and date always give the same list; the rotation moves each day.
    /// Order: morning skincare, focus-area tasks, other areas, evening skincare.
    public static func tasks(for inputs: PlanInputs, quarter: Quarter, dayIndex: Int) -> [DayTask] {
        let am = DayTask(id: TaskLibrary.skincareAM, title: SkincareRoutine.morning(inputs.skin, inputs.routine), tag: "Skincare · AM")
        let pm = DayTask(id: TaskLibrary.skincarePM, title: SkincareRoutine.evening(inputs.skin, inputs.routine), tag: "Skincare · PM")
        let middleCount = max(0, inputs.time.taskCount - 2)

        let cards = TaskLibrary.pool.filter { $0.fits(quarter) }
        var picked: [TaskCard] = []
        func pick(from list: [TaskCard], offset: Int) {
            guard !list.isEmpty else { return }
            for step in 0..<list.count {
                let c = list[(offset + step) % list.count]
                if !picked.contains(c) { picked.append(c); return }
            }
        }
        // Quarter-only cards (closet reset, capsule outfit...) come first when they exist.
        let quarterCards = cards.filter { !$0.quarters.isEmpty }
        if let special = quarterCards.first, middleCount > 0 { picked.append(special) }
        // One task from each focus area, then the remaining areas in audit order.
        let areas = inputs.focusAreas + LifeArea.allCases.filter { !inputs.focusAreas.contains($0) }
        var round = 0
        while picked.count < middleCount, round < 4 {
            for area in areas where picked.count < middleCount {
                pick(from: cards.filter { $0.area == area && $0.quarters.isEmpty }, offset: dayIndex + round * 3)
            }
            round += 1
        }
        let middle = picked.prefix(middleCount).map { DayTask(id: $0.id, title: $0.title, tag: $0.tag) }
        return [am] + middle + [pm]
    }

    /// Day number used for rotation (days since 1 Jan 2001, in the user's calendar).
    public static func dayIndex(for date: Date, calendar: Calendar = .current) -> Int {
        let start = calendar.startOfDay(for: Date(timeIntervalSinceReferenceDate: 0))
        return calendar.dateComponents([.day], from: start, to: calendar.startOfDay(for: date)).day ?? 0
    }

    /// "2027-01-05", the key tasks are saved under.
    public static func dayKey(_ date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }
}

public enum Streak {
    /// Days in a row with at least one task done, ending today (or yesterday, if today has nothing yet).
    public static func current(doneDays: Set<String>, today: Date, calendar: Calendar = .current) -> Int {
        var day = calendar.startOfDay(for: today)
        if !doneDays.contains(DailyPlan.dayKey(day, calendar: calendar)) {
            guard let y = calendar.date(byAdding: .day, value: -1, to: day) else { return 0 }
            day = y
        }
        var count = 0
        while doneDays.contains(DailyPlan.dayKey(day, calendar: calendar)) {
            count += 1
            guard let prev = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = prev
        }
        return count
    }
}
