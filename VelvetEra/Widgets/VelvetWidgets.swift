import AppIntents
import SwiftUI
import UIKit
import VelvetKit
import WidgetKit

// Velvet Era widgets (1.1): today's list you can tick, the streak ring (Home Screen, Lock Screen, StandBy)
// and the era / vision board card. Data comes from the snapshot the app writes to the App Group.

@main
struct VelvetWidgets: WidgetBundle {
    var body: some Widget {
        TodayWidget()
        StreakWidget()
        EraWidget()
    }
}

// MARK: - Colours (same as the app)

enum WColor {
    static let bg = Color(red: 0.965, green: 0.937, blue: 0.906)     // #F6EFE7
    static let card = Color.white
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
    static func serif(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> Font { .system(size: size, weight: weight, design: .serif) }
    static func serifItalic(_ size: CGFloat) -> Font { .system(size: size, weight: .regular, design: .serif).italic() }
}

// MARK: - Timeline

struct VelvetEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot?
    let photo: Data?

    var day: WidgetDay? { snapshot?.day(on: date) }
}

struct VelvetProvider: TimelineProvider {
    func placeholder(in context: Context) -> VelvetEntry { .sample }

    func getSnapshot(in context: Context, completion: @escaping (VelvetEntry) -> Void) {
        completion(context.isPreview && WidgetStore.load() == nil ? .sample : current(on: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<VelvetEntry>) -> Void) {
        // Now, then a fresh list at midnight.
        let now = Date.now
        let midnight = Calendar.current.startOfDay(for: Calendar.current.date(byAdding: .day, value: 1, to: now) ?? now)
        completion(Timeline(entries: [current(on: now), current(on: midnight)], policy: .atEnd))
    }

    private func current(on date: Date) -> VelvetEntry {
        VelvetEntry(date: date, snapshot: WidgetStore.load(), photo: WidgetStore.photoURL.flatMap { try? Data(contentsOf: $0) })
    }
}

extension VelvetEntry {
    /// For the widget gallery before she has a plan.
    static var sample: VelvetEntry {
        let today = DailyPlan.dayKey(.now)
        var snapshot = WidgetSnapshot(name: "Maya", eraID: "soft_life", customEra: "",
                                      boardLine: "She keeps the promises she makes to herself.",
                                      inputs: PlanInputs(), startedAt: .now, isPro: true, done: [:], custom: [:])
        let ids = snapshot.day(on: .now).tasks.prefix(3).map(\.id)
        snapshot.done[today] = Array(ids)
        for back in 1...11 {
            if let d = Calendar.current.date(byAdding: .day, value: -back, to: .now) { snapshot.done[DailyPlan.dayKey(d)] = ["x"] }
        }
        return VelvetEntry(date: .now, snapshot: snapshot, photo: nil)
    }
}

// MARK: - Tick intent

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

// MARK: - Shared pieces

struct NoPlanView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Velvet Era").font(.serif(16)).foregroundStyle(WColor.ink)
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
                Text("\(streak)").font(.serif(24)).foregroundStyle(WColor.ink).minimumScaleFactor(0.6)
                Text(streak == 1 ? "day" : "days").font(.system(size: 10, weight: .medium)).foregroundStyle(WColor.muted)
            }
        }
    }
}

// MARK: - Today's list (medium, large)

struct TodayWidget: Widget {
    let kind: String = WidgetStore.kind.today

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: VelvetProvider()) { entry in
            TodayWidgetView(entry: entry).containerBackground(WColor.bg, for: .widget)
        }
        .configurationDisplayName("Today's list")
        .description("Tick off today's tasks right from your Home Screen.")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}

struct TodayWidgetView: View {
    let entry: VelvetEntry
    @Environment(\.widgetFamily) private var family

    private var rows: Int { family == .systemLarge ? 8 : 3 }

    var body: some View {
        if let snapshot = entry.snapshot, let day = entry.day {
            VStack(alignment: .leading, spacing: family == .systemLarge ? 8 : 6) {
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
                Text("Today").font(.serif(17)).foregroundStyle(WColor.ink)
                Text(s.era.name.lowercased()).font(.serifItalic(12)).foregroundStyle(WColor.accent).lineLimit(1)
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
            Text("All done today. She keeps her promises.").font(.serifItalic(12)).foregroundStyle(WColor.accent)
        } else if day.tasks.count > rows {
            Text("\(day.tasks.count - rows) more in the app").font(.caption2).foregroundStyle(WColor.muted)
        }
    }
}

// MARK: - Streak ring (small, Lock Screen, StandBy)

struct StreakWidget: Widget {
    let kind: String = WidgetStore.kind.streak

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: VelvetProvider()) { entry in
            StreakWidgetView(entry: entry)
        }
        .configurationDisplayName("Streak")
        .description("Your streak and today's progress.")
        .supportedFamilies([.systemSmall, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct StreakWidgetView: View {
    let entry: VelvetEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .accessoryCircular: circular.containerBackground(for: .widget) { AccessoryWidgetBackground() }
        case .accessoryRectangular: rectangular.containerBackground(for: .widget) { Color.clear }
        case .accessoryInline: inline.containerBackground(for: .widget) { Color.clear }
        default: small.containerBackground(WColor.bg, for: .widget)
        }
    }

    private var day: WidgetDay? { entry.day }

    private var leftText: String {
        guard let day else { return "Open Velvet Era" }
        if day.tasks.isEmpty { return "No tasks yet" }
        return day.left == 0 ? "All done today" : "\(day.left) left today"
    }

    private var small: some View {
        VStack(spacing: 8) {
            StreakRing(progress: day?.progress ?? 0, streak: day?.streak ?? 0)
                .padding(.horizontal, 10)
            Text(leftText).font(.caption.weight(.semibold)).foregroundStyle(WColor.ink).lineLimit(1)
        }
    }

    private var circular: some View {
        Gauge(value: day?.progress ?? 0) {
            Image(systemName: "flame.fill")
        } currentValueLabel: {
            VStack(spacing: 0) {
                Image(systemName: "flame.fill").font(.system(size: 10))
                Text("\(day?.streak ?? 0)").font(.system(size: 16, weight: .semibold, design: .serif))
            }
        }
        .gaugeStyle(.accessoryCircularCapacity)
        .widgetAccentable()
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 1) {
            if let next = day?.next {
                Text("Next: \(next.title)").font(.headline).lineLimit(2)
            } else {
                Text(day == nil ? "Velvet Era" : "All done today").font(.headline).lineLimit(1)
            }
            Text("\(Image(systemName: "flame.fill")) \(day?.streak ?? 0) · \(leftText)").font(.caption).lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .widgetAccentable()
    }

    private var inline: some View {
        Text("\(Image(systemName: "flame.fill")) \(day?.streak ?? 0) days · \(leftText)")
    }
}

// MARK: - Era / vision board (small, medium)

struct EraWidget: Widget {
    let kind: String = WidgetStore.kind.era

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: VelvetProvider()) { entry in
            EraWidgetView(entry: entry)
        }
        .configurationDisplayName("My era")
        .description("Your era and vision board line, over a photo from your board.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}

struct EraWidgetView: View {
    let entry: VelvetEntry
    @Environment(\.widgetFamily) private var family

    private var image: UIImage? { entry.photo.flatMap(UIImage.init(data:)) }
    private var era: Era { entry.snapshot?.era ?? Era.all[0] }
    private var line: String { entry.snapshot?.boardLine ?? "She keeps the promises she makes to herself." }
    private var onPhoto: Bool { image != nil }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Spacer(minLength: 0)
            Text("MY ERA").font(.system(size: 9, weight: .semibold)).kerning(1.2)
                .foregroundStyle(onPhoto ? .white.opacity(0.85) : WColor.accent)
            Text(era.name).font(.serif(family == .systemSmall ? 17 : 21))
                .foregroundStyle(onPhoto ? .white : WColor.ink)
                .lineLimit(2).minimumScaleFactor(0.8)
            Text(line).font(.serifItalic(family == .systemSmall ? 11 : 13))
                .foregroundStyle(onPhoto ? .white.opacity(0.92) : WColor.muted)
                .lineLimit(family == .systemSmall ? 3 : 2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        .padding(14)
        .containerBackground(for: .widget) { background }
    }

    @ViewBuilder private var background: some View {
        if let image {
            ZStack {
                Image(uiImage: image).resizable().scaledToFill()
                LinearGradient(colors: [.clear, .black.opacity(0.55)], startPoint: .center, endPoint: .bottom)
            }
        } else {
            let p = era.palette
            // The era's lightest colour into blush, so the dark text always reads.
            LinearGradient(colors: [WColor.hex(p.first ?? "#F6EFE7"), WColor.blush],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
}
