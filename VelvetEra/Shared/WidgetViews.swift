import AppIntents
import SwiftUI
import UIKit
import VelvetKit
import WidgetKit

// The widget designs, shared by the widget extension and the app (the app's "Add widgets" guide shows them
// with her own data). Each widget is a content view plus, where it has one, a background; the widget wraps
// them in `containerBackground`, the app in a rounded tile.

// MARK: - Colours and type (same as the app)

enum WColor {
    static let bg = Color(red: 0.965, green: 0.937, blue: 0.906)     // #F6EFE7
    static let blush = Color(red: 0.953, green: 0.863, blue: 0.867)  // #F3DCDD
    static let rose = Color(red: 0.910, green: 0.706, blue: 0.722)   // #E8B4B8
    static let accent = Color(red: 0.557, green: 0.310, blue: 0.341) // #8E4F57
    static let ink = Color(red: 0.231, green: 0.165, blue: 0.165)    // #3B2A2A
    static let muted = Color(red: 0.431, green: 0.353, blue: 0.341)  // #6E5A57

    static func hex(_ s: String) -> Color {
        let v = UInt64(s.trimmingCharacters(in: CharacterSet(charactersIn: "#")), radix: 16) ?? 0
        return Color(red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255)
    }
}

extension Font {
    static func wSerif(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> Font { .system(size: size, weight: weight, design: .serif) }
    static func wSerifItalic(_ size: CGFloat) -> Font { .system(size: size, weight: .regular, design: .serif).italic() }
}

// MARK: - Entry

struct VelvetEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot?
    let photo: Data?

    var day: WidgetDay? { snapshot?.day(on: date) }

    /// For the widget gallery before she has a plan.
    static var sample: VelvetEntry {
        let today = DailyPlan.dayKey(.now)
        var snapshot = WidgetSnapshot(name: "Maya", eraID: "soft_life", customEra: "",
                                      boardLine: "She keeps the promises she makes to herself.",
                                      inputs: PlanInputs(), startedAt: .now, isPro: true, done: [:], custom: [:])
        snapshot.done[today] = Array(snapshot.day(on: .now).tasks.prefix(3).map(\.id))
        for back in 1...11 {
            if let d = Calendar.current.date(byAdding: .day, value: -back, to: .now) { snapshot.done[DailyPlan.dayKey(d)] = ["x"] }
        }
        return VelvetEntry(date: .now, snapshot: snapshot, photo: nil)
    }
}

// MARK: - Tick intent (runs in the widget)

struct ToggleTaskIntent: AppIntent {
    static let title: LocalizedStringResource = "Tick off a task"
    static let isDiscoverable = false

    @Parameter(title: "Task") var taskID: String
    @Parameter(title: "Day") var dayKey: String

    init() {}
    init(taskID: String, dayKey: String) {
        self.taskID = taskID
        self.dayKey = dayKey
    }

    func perform() async throws -> some IntentResult {
        WidgetStore.toggle(taskID: taskID, dayKey: dayKey)
        return .result()
    }
}

// MARK: - Pieces

struct NoPlanView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Velvet Era").font(.wSerif(16)).foregroundStyle(WColor.ink)
            Text("Open the app to make your plan.").font(.caption).foregroundStyle(WColor.muted)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

struct ProgressLine: View {
    let value: Double
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(WColor.blush)
                Capsule().fill(WColor.accent).frame(width: max(6, geo.size.width * value))
            }
        }
        .frame(height: 5)
    }
}

struct StreakRing: View {
    let progress: Double
    let streak: Int
    var lineWidth: CGFloat = 9

    var body: some View {
        ZStack {
            Circle().stroke(WColor.blush, lineWidth: lineWidth)
            Circle().trim(from: 0, to: max(0.001, progress))
                .stroke(WColor.accent, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 0) {
                Image(systemName: "flame.fill").font(.system(size: 15)).foregroundStyle(WColor.accent)
                Text("\(streak)").font(.wSerif(24)).foregroundStyle(WColor.ink).minimumScaleFactor(0.6)
                Text(streak == 1 ? "day" : "days").font(.system(size: 10, weight: .medium)).foregroundStyle(WColor.muted)
            }
        }
    }
}

// MARK: - Today's list

struct TodayListContent: View {
    let entry: VelvetEntry
    let large: Bool

    private var rows: Int { large ? 8 : 3 }

    var body: some View {
        if let snapshot = entry.snapshot, let day = entry.day {
            VStack(alignment: .leading, spacing: large ? 8 : 6) {
                header(snapshot, day)
                ProgressLine(value: day.progress)
                ForEach(shown(day)) { item in row(item, day: day) }
                Spacer(minLength: 0)
                footer(day)
            }
        } else {
            NoPlanView()
        }
    }

    /// Unticked tasks first, so the next thing to do is always on the widget.
    private func shown(_ day: WidgetDay) -> [WidgetDay.Item] {
        Array((day.tasks.filter { !$0.done } + day.tasks.filter(\.done)).prefix(rows))
    }

    private func header(_ s: WidgetSnapshot, _ day: WidgetDay) -> some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 1) {
                Text("Today").font(.wSerif(17)).foregroundStyle(WColor.ink)
                Text(s.era.name.lowercased()).font(.wSerifItalic(12)).foregroundStyle(WColor.accent).lineLimit(1)
            }
            Spacer()
            Label("\(day.streak)", systemImage: "flame.fill").font(.caption.weight(.semibold)).foregroundStyle(WColor.accent)
            Text("\(day.doneCount) of \(day.tasks.count)").font(.caption.weight(.semibold)).foregroundStyle(WColor.ink)
        }
    }

    private func row(_ item: WidgetDay.Item, day: WidgetDay) -> some View {
        Button(intent: ToggleTaskIntent(taskID: item.id, dayKey: day.dayKey)) {
            HStack(spacing: 8) {
                Image(systemName: item.done ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 17)).foregroundStyle(item.done ? WColor.accent : WColor.rose)
                Text(item.task.title).font(.system(size: 13))
                    .strikethrough(item.done, color: WColor.muted)
                    .foregroundStyle(item.done ? WColor.muted : WColor.ink)
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder private func footer(_ day: WidgetDay) -> some View {
        if day.lockedCount > 0 {
            Text("+\(day.lockedCount) more in your plan with Pro").font(.caption2.weight(.medium)).foregroundStyle(WColor.accent)
        } else if day.left == 0, !day.tasks.isEmpty {
            Text("All done today. She keeps her promises.").font(.wSerifItalic(12)).foregroundStyle(WColor.accent)
        } else if day.tasks.count > rows {
            Text("\(day.tasks.count - rows) more in the app").font(.caption2).foregroundStyle(WColor.muted)
        }
    }
}

// MARK: - Streak

struct StreakText {
    let day: WidgetDay?

    var left: String {
        guard let day else { return "Open Velvet Era" }
        if day.tasks.isEmpty { return "No tasks yet" }
        return day.left == 0 ? "All done today" : "\(day.left) left today"
    }
}

struct StreakSmallContent: View {
    let entry: VelvetEntry
    var body: some View {
        VStack(spacing: 8) {
            StreakRing(progress: entry.day?.progress ?? 0, streak: entry.day?.streak ?? 0)
                .padding(.horizontal, 10)
            Text(StreakText(day: entry.day).left).font(.caption.weight(.semibold)).foregroundStyle(WColor.ink).lineLimit(1)
        }
    }
}

struct StreakCircularContent: View {
    let entry: VelvetEntry
    var body: some View {
        Gauge(value: entry.day?.progress ?? 0) {
            Image(systemName: "flame.fill")
        } currentValueLabel: {
            VStack(spacing: 0) {
                Image(systemName: "flame.fill").font(.system(size: 10))
                Text("\(entry.day?.streak ?? 0)").font(.system(size: 16, weight: .semibold, design: .serif))
            }
        }
        .gaugeStyle(.accessoryCircularCapacity)
    }
}

struct StreakRectangularContent: View {
    let entry: VelvetEntry
    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            if let next = entry.day?.next {
                Text("Next: \(next.title)").font(.headline).lineLimit(2)
            } else {
                Text(entry.day == nil ? "Velvet Era" : "All done today").font(.headline).lineLimit(1)
            }
            Text("\(Image(systemName: "flame.fill")) \(entry.day?.streak ?? 0) · \(StreakText(day: entry.day).left)")
                .font(.caption).lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct StreakInlineContent: View {
    let entry: VelvetEntry
    var body: some View {
        Text("\(Image(systemName: "flame.fill")) \(entry.day?.streak ?? 0) days · \(StreakText(day: entry.day).left)")
    }
}

// MARK: - My era

struct EraContent: View {
    let entry: VelvetEntry
    let small: Bool

    private var era: Era { entry.snapshot?.era ?? Era.all[0] }
    private var line: String { entry.snapshot?.boardLine ?? "She keeps the promises she makes to herself." }
    private var onPhoto: Bool { entry.photo.flatMap(UIImage.init(data:)) != nil }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Spacer(minLength: 0)
            Text("MY ERA").font(.system(size: 9, weight: .semibold)).kerning(1.2)
                .foregroundStyle(onPhoto ? .white.opacity(0.85) : WColor.accent)
            Text(era.name).font(.wSerif(small ? 17 : 21))
                .foregroundStyle(onPhoto ? .white : WColor.ink)
                .lineLimit(2).minimumScaleFactor(0.8)
            Text(line).font(.wSerifItalic(small ? 11 : 13))
                .foregroundStyle(onPhoto ? .white.opacity(0.92) : WColor.muted)
                .lineLimit(small ? 3 : 2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        .padding(14)
    }
}

struct EraBackground: View {
    let entry: VelvetEntry

    var body: some View {
        if let image = entry.photo.flatMap(UIImage.init(data:)) {
            ZStack {
                Image(uiImage: image).resizable().scaledToFill()
                LinearGradient(colors: [.clear, .black.opacity(0.55)], startPoint: .center, endPoint: .bottom)
            }
        } else {
            // The era's lightest colour into blush, so the dark text always reads.
            let p = (entry.snapshot?.era ?? Era.all[0]).palette
            LinearGradient(colors: [WColor.hex(p.first ?? "#F6EFE7"), WColor.blush],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
}
