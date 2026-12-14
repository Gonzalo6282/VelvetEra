import SwiftUI
import VelvetKit
import WidgetKit

// Velvet Era widgets (1.1): today's list you can tick, the streak ring (Home Screen, Lock Screen, StandBy)
// and the era / vision board card. Data comes from the snapshot the app writes to the App Group.
// The designs live in Shared/WidgetViews.swift (the app's "Add widgets" guide shows the same views).

@main
struct VelvetWidgets: WidgetBundle {
    var body: some Widget {
        TodayWidget()
        StreakWidget()
        EraWidget()
    }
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

    var body: some View { TodayListContent(entry: entry, large: family == .systemLarge) }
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
        case .accessoryCircular:
            StreakCircularContent(entry: entry).widgetAccentable()
                .containerBackground(for: .widget) { AccessoryWidgetBackground() }
        case .accessoryRectangular:
            StreakRectangularContent(entry: entry).widgetAccentable()
                .containerBackground(for: .widget) { Color.clear }
        case .accessoryInline:
            StreakInlineContent(entry: entry).containerBackground(for: .widget) { Color.clear }
        default:
            StreakSmallContent(entry: entry).containerBackground(WColor.bg, for: .widget)
        }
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

    var body: some View {
        EraContent(entry: entry, small: family == .systemSmall)
            .containerBackground(for: .widget) { EraBackground(entry: entry) }
    }
}
