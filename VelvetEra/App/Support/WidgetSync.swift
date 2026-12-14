import Foundation
import SwiftData
import UIKit
import VelvetKit
import WidgetKit

/// Keeps the Home Screen and Lock Screen widgets in step with the app.
/// The app writes a small snapshot to the App Group; ticks made on a widget come back through `syncFromWidgets`.
@MainActor
enum WidgetSync {
    /// Days of ticks the widgets get (enough for the streak).
    private static let historyDays = 400

    /// Saves ticks made on the widgets, then writes a fresh snapshot.
    static func refresh(_ context: ModelContext) {
        syncFromWidgets(context)
        publish(context)
    }

    static func syncFromWidgets(_ context: ModelContext) {
        let pending = WidgetStore.takePending()
        guard !pending.isEmpty else { return }
        let done = (try? context.fetch(FetchDescriptor<DoneTask>())) ?? []
        for toggle in pending {
            let existing = done.filter { $0.dayKey == toggle.dayKey && $0.taskID == toggle.taskID }
            if toggle.done, existing.isEmpty {
                context.insert(DoneTask(dayKey: toggle.dayKey, taskID: toggle.taskID))
            } else if !toggle.done {
                existing.forEach(context.delete)
            }
        }
        try? context.save()
    }

    static func publish(_ context: ModelContext, photoChanged: Bool = false) {
        guard let profile = try? context.fetch(FetchDescriptor<Profile>()).first else { return }
        let since = DailyPlan.dayKey(Calendar.current.date(byAdding: .day, value: -historyDays, to: .now) ?? .now)
        let doneTasks = ((try? context.fetch(FetchDescriptor<DoneTask>())) ?? []).filter { $0.dayKey >= since }
        let customTasks = ((try? context.fetch(FetchDescriptor<CustomTask>(sortBy: [SortDescriptor(\.createdAt)]))) ?? [])
            .filter { $0.dayKey >= DailyPlan.dayKey(.now) }

        var done: [String: [String]] = [:]
        for d in doneTasks { done[d.dayKey, default: []].append(d.taskID) }
        var custom: [String: [WidgetSnapshot.Custom]] = [:]
        for c in customTasks { custom[c.dayKey, default: []].append(.init(id: "custom-" + c.id.uuidString, title: c.title)) }

        let snapshot = WidgetSnapshot(
            name: profile.name, eraID: profile.eraID, customEra: profile.customEra, boardLine: profile.boardLine,
            inputs: profile.inputs, startedAt: profile.startedAt, isPro: Pro.isActive,
            done: done, custom: custom)
        let changed = snapshot != WidgetStore.load()
        if changed { WidgetStore.save(snapshot) }
        let photoMissing = WidgetStore.photoURL.map { !FileManager.default.fileExists(atPath: $0.path) } ?? false
        if photoChanged || photoMissing { savePhoto(context) }
        if changed || photoChanged { WidgetCenter.shared.reloadAllTimelines() }
    }

    /// The first vision board photo, small enough for a widget.
    private static func savePhoto(_ context: ModelContext) {
        guard let url = WidgetStore.photoURL else { return }
        var descriptor = FetchDescriptor<BoardPhoto>(sortBy: [SortDescriptor(\.createdAt)])
        descriptor.fetchLimit = 1
        guard let data = (try? context.fetch(descriptor))?.first?.photo, let image = UIImage(data: data) else {
            try? FileManager.default.removeItem(at: url)
            return
        }
        let side: CGFloat = 700
        let scale = min(1, side / max(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let small = UIGraphicsImageRenderer(size: size, format: format).image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
        try? small.jpegData(compressionQuality: 0.8)?.write(to: url, options: .atomic)
    }
}
