import Foundation

/// What the app shares with its widgets, through the App Group. The app writes it; the widget reads it and
/// works out today's list itself, so it is right even on a day the app hasn't been opened yet.
public struct WidgetSnapshot: Codable, Sendable, Equatable {
    public struct Custom: Codable, Sendable, Equatable {
        public var id: String
        public var title: String
        public init(id: String, title: String) { self.id = id; self.title = title }
    }

    /// A tick or untick made on the widget, waiting for the app to save it.
    public struct Toggle: Codable, Sendable, Equatable {
        public var dayKey: String
        public var taskID: String
        public var done: Bool
        public init(dayKey: String, taskID: String, done: Bool) {
            self.dayKey = dayKey; self.taskID = taskID; self.done = done
        }
    }

    public var name: String
    public var eraID: String
    public var customEra: String
    public var boardLine: String
    public var inputs: PlanInputs
    public var startedAt: Date
    public var isPro: Bool
    /// Ticked task IDs by day key ("2027-01-05"), recent days only.
    public var done: [String: [String]]
    /// Her own tasks by day key.
    public var custom: [String: [Custom]]
    public var pending: [Toggle]

    public init(name: String, eraID: String, customEra: String, boardLine: String, inputs: PlanInputs,
                startedAt: Date, isPro: Bool, done: [String: [String]], custom: [String: [Custom]],
                pending: [Toggle] = []) {
        self.name = name; self.eraID = eraID; self.customEra = customEra; self.boardLine = boardLine
        self.inputs = inputs; self.startedAt = startedAt; self.isPro = isPro
        self.done = done; self.custom = custom; self.pending = pending
    }

    public var era: Era { Era.named(eraID, custom: customEra) }

    /// Ticks or unticks a task (from the widget) and remembers it for the app.
    public mutating func toggle(taskID: String, dayKey: String) {
        var set = Set(done[dayKey] ?? [])
        let nowDone = !set.contains(taskID)
        if nowDone { set.insert(taskID) } else { set.remove(taskID) }
        done[dayKey] = Array(set)
        pending.removeAll { $0.dayKey == dayKey && $0.taskID == taskID }
        pending.append(Toggle(dayKey: dayKey, taskID: taskID, done: nowDone))
    }

    /// Today as the widgets show it.
    public func day(on date: Date, calendar: Calendar = .current) -> WidgetDay {
        let key = DailyPlan.dayKey(date, calendar: calendar)
        let plan = PlanCalendar(startedOn: startedAt, calendar: calendar)
        let quarter = plan.current(on: date)
        let planTasks = DailyPlan.tasks(for: inputs, quarter: quarter, dayIndex: DailyPlan.dayIndex(for: date, calendar: calendar))
        let own = (custom[key] ?? []).map { DayTask(id: $0.id, title: $0.title, tag: "Your task", isCustom: true) }
        let visible = isPro ? planTasks + own : Array(planTasks.prefix(DailyPlan.freeTaskCount))
        let doneToday = Set(done[key] ?? [])
        let doneDays = Set(done.filter { !$0.value.isEmpty }.map(\.key))
        return WidgetDay(
            dayKey: key,
            tasks: visible.map { WidgetDay.Item(task: $0, done: doneToday.contains($0.id)) },
            lockedCount: isPro ? 0 : max(0, planTasks.count - DailyPlan.freeTaskCount),
            streak: Streak.current(doneDays: doneDays, today: date, calendar: calendar),
            quarter: quarter,
            week: plan.week(on: date))
    }
}

/// One day of tasks, ready to draw.
public struct WidgetDay: Sendable, Equatable {
    public struct Item: Sendable, Equatable, Identifiable {
        public let task: DayTask
        public let done: Bool
        public var id: String { task.id }
    }

    public let dayKey: String
    public let tasks: [Item]
    public let lockedCount: Int
    public let streak: Int
    public let quarter: Quarter
    public let week: Int

    public var doneCount: Int { tasks.filter(\.done).count }
    public var progress: Double { tasks.isEmpty ? 0 : Double(doneCount) / Double(tasks.count) }
    public var next: DayTask? { tasks.first { !$0.done }?.task }
    public var left: Int { tasks.count - doneCount }
}

/// The App Group files: the snapshot and one board photo.
public enum WidgetStore {
    public static let appGroup = "group.com.sliceoflife.velvetera"
    public static let kind = (today: "VelvetToday", streak: "VelvetStreak", era: "VelvetEra")

    public static var folder: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup)
    }
    static var snapshotURL: URL? { folder?.appendingPathComponent("widget-snapshot.json") }
    public static var photoURL: URL? { folder?.appendingPathComponent("widget-board.jpg") }

    public static func load() -> WidgetSnapshot? {
        guard let url = snapshotURL, let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }

    public static func save(_ snapshot: WidgetSnapshot) {
        guard let url = snapshotURL, let data = try? JSONEncoder().encode(snapshot) else { return }
        try? data.write(to: url, options: .atomic)
    }

    /// Used by the widget's tick button.
    public static func toggle(taskID: String, dayKey: String) {
        guard var snapshot = load() else { return }
        snapshot.toggle(taskID: taskID, dayKey: dayKey)
        save(snapshot)
    }

    /// Ticks made on the widget since the app last looked, cleared once the app has saved them.
    public static func takePending() -> [WidgetSnapshot.Toggle] {
        guard var snapshot = load(), !snapshot.pending.isEmpty else { return [] }
        let pending = snapshot.pending
        snapshot.pending = []
        save(snapshot)
        return pending
    }
}
