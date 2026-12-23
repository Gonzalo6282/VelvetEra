import SliceAnalytics
import SlicePurchases
import SwiftData
import SwiftUI
import UIKit
import VelvetKit

/// The daily loop: open, tick 5-9 tasks, see the streak, close (build doc › Features).
struct TodayView: View {
    let profile: Profile

    @Environment(\.modelContext) private var context
    @Query private var done: [DoneTask]
    @Query(sort: \CustomTask.createdAt) private var custom: [CustomTask]
    @Query private var closet: [ClosetItem]
    @Query private var choices: [OutfitChoice]
    @State private var draft = ""
    @State private var outfitShift = 0
    @State private var showCloset = false
    @State private var showWidgetGuide = false
    @AppStorage("widgetCardSeen") private var widgetCardSeen = false
    @AppStorage("newYearCardSeen") private var newYearCardSeen = false
    /// Debug builds only (Me › Testing): show the new-year card before January.
    @AppStorage("debugNewYearCard") private var debugNewYearCard = false
    @State private var showEraPicker = false
    @State private var quick = QuickActions.shared
    @AppStorage("lastStreakOffer") private var lastStreakOffer = 0.0
    @FocusState private var addFocused: Bool

    private var now: Date { .now }
    private var key: String { DailyPlan.dayKey(now) }
    private var calendar: PlanCalendar { profile.calendar }
    private var quarter: Quarter { calendar.current(on: now) }
    private var isPro: Bool { Pro.isActive }

    private var planTasks: [DayTask] {
        DailyPlan.tasks(for: profile.inputs, quarter: quarter, dayIndex: DailyPlan.dayIndex(for: now))
    }
    private var todaysCustom: [DayTask] {
        custom.filter { $0.dayKey == key }.map { DayTask(id: "custom-" + $0.id.uuidString, title: $0.title, tag: "Your task", isCustom: true) }
    }
    private var visible: [DayTask] { isPro ? planTasks + todaysCustom : Array(planTasks.prefix(DailyPlan.freeTaskCount)) }
    private var lockedCount: Int { isPro ? 0 : max(0, planTasks.count - DailyPlan.freeTaskCount) }
    private var doneToday: Set<String> { Set(done.filter { $0.dayKey == key }.map(\.taskID)) }
    private var doneCount: Int { visible.filter { doneToday.contains($0.id) }.count }
    private var streak: Int { Streak.current(doneDays: Set(done.map(\.dayKey)), today: now) }

    private var showNewYearCard: Bool {
        !newYearCardSeen && !Demo.isOn && (NewYear.isEraMoment(profile) || debugNewYearCard)
    }

    var body: some View {
        ScrollViewReader { proxy in
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                header
                if showNewYearCard {
                    NewYearCard(year: calendar.year,
                                open: {
                                    newYearCardSeen = true; debugNewYearCard = false; showEraPicker = true
                                    AppAnalytics.shared.log(.newYearEraOpened)
                                },
                                close: { withAnimation { newYearCardSeen = true; debugNewYearCard = false } })
                } else if !widgetCardSeen, !Demo.isOn {
                    WidgetNewsCard(open: { widgetCardSeen = true; showWidgetGuide = true },
                                   close: { withAnimation { widgetCardSeen = true } })
                }
                if quarter == .q1 { closetBanner }
                if quarter >= .q2, let outfit = todaysOutfit { outfitCard(outfit) }
                VStack(spacing: 8) {
                    ForEach(visible) { task in taskRow(task) }
                    if lockedCount > 0 { lockedRow }
                    addRow.id("addRow")
                }
            }
            .padding(.horizontal, 20).padding(.bottom, 24)
            .readableColumn()
        }
        .scrollDismissesKeyboard(.interactively)
        // Quick action "Add a task": scroll to the field and open the keyboard.
        .task(id: quick.pending) {
            guard quick.pending == .addTask else { return }
            quick.pending = nil
            AppAnalytics.shared.log(.quickAction, ["action": "add_task"])
            try? await Task.sleep(for: .milliseconds(450))
            withAnimation { proxy.scrollTo("addRow", anchor: .bottom) }
            addFocused = true
        }
        }
        .sheet(isPresented: $showEraPicker) {
            NavigationStack {
                EraPickerSheet(profile: profile).toolbar {
                    ToolbarItem(placement: .confirmationAction) { Button("Done") { showEraPicker = false } }
                }
            }
        }
        .sheet(isPresented: $showWidgetGuide) {
            NavigationStack {
                WidgetGuideView().toolbar {
                    ToolbarItem(placement: .confirmationAction) { Button("Done") { showWidgetGuide = false } }
                }
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { addFocused = false }
            }
        }
        .background(VelvetColor.bg)
        .navigationTitle("Today")
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showCloset) { NavigationStack { ClosetResetView(profile: profile) } }
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(now.formatted(.dateTime.weekday(.wide)) + " · \(quarter.label), week \(calendar.week(on: now))")
                    .font(.subheadline).foregroundStyle(VelvetColor.muted)
                Spacer()
                Label("\(streak) day\(streak == 1 ? "" : "s")", systemImage: "flame")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(VelvetColor.ink)
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(VelvetColor.card, in: Capsule())
                    .accessibilityLabel("Streak: \(streak) days")
            }
            Text(profile.name.isEmpty ? "Today" : "Hi, \(profile.name)").font(.velvetTitle()).foregroundStyle(VelvetColor.ink)
            Text(profile.era.name.lowercased()).font(.velvetItalic()).foregroundStyle(VelvetColor.accent)
            HStack(spacing: 12) {
                ProgressBar(value: visible.isEmpty ? 0 : Double(doneCount) / Double(visible.count))
                Text("\(doneCount) of \(visible.count)").font(.subheadline.weight(.semibold)).foregroundStyle(VelvetColor.ink)
            }
        }
        .padding(.top, 16)
    }

    private var closetBanner: some View {
        Button {
            PaywallService.shared.gate(.quarterLocked) { showCloset = true }
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("This week: closet reset").font(.subheadline.weight(.semibold))
                    Text("Keep your 12 favourite pieces · 10 min").font(.caption).foregroundStyle(VelvetColor.muted)
                }
                Spacer()
                Image(systemName: "arrow.right").foregroundStyle(VelvetColor.accent)
            }
            .foregroundStyle(VelvetColor.ink)
            .padding(14)
            .background(VelvetColor.blush, in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }

    // MARK: Outfit of the day (Q2 onwards)

    private var keptOutfits: [Outfit] {
        let kept = Set(choices.filter(\.kept).map(\.outfitID))
        return CapsuleBuilder.outfits(from: closet.map(\.piece)).filter { kept.contains($0.id) }
    }

    private var todaysOutfit: Outfit? {
        let list = keptOutfits
        guard !list.isEmpty else { return nil }
        return list[(DailyPlan.dayIndex(for: now) + outfitShift) % list.count]
    }

    private func outfitCard(_ outfit: Outfit) -> some View {
        Card {
            Text("Outfit of the day").font(.caption.weight(.semibold)).foregroundStyle(VelvetColor.accent)
            Text(outfit.name).font(.headline).foregroundStyle(VelvetColor.ink)
            HStack(spacing: 8) {
                ForEach(outfit.pieceIDs, id: \.self) { id in
                    PiecePhoto(item: closet.first { $0.id.uuidString == id }).frame(width: 56, height: 56)
                }
                Spacer()
                Button("Swap") { outfitShift += 1 }.buttonStyle(.small)
            }
        }
    }

    // MARK: Rows

    private func taskRow(_ task: DayTask) -> some View {
        let isDone = doneToday.contains(task.id)
        return Button { toggle(task) } label: {
            HStack(spacing: 12) {
                Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(isDone ? VelvetColor.accent : VelvetColor.rose)
                VStack(alignment: .leading, spacing: 2) {
                    Text(task.title).font(.body.weight(.medium))
                        .foregroundStyle(isDone ? VelvetColor.muted : VelvetColor.ink)
                        .strikethrough(isDone, color: VelvetColor.muted)
                        .multilineTextAlignment(.leading)
                    Text(task.tag).font(.caption).foregroundStyle(VelvetColor.muted)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14).padding(.vertical, 12)
            .frame(minHeight: 56)
            .background(VelvetColor.card, in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isDone ? .isSelected : [])
        .contextMenu {
            if task.isCustom {
                Button("Delete", role: .destructive) { deleteCustom(task) }
            }
        }
    }

    private var lockedRow: some View {
        Button {
            PaywallService.shared.gate(.taskLimit) {}
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "lock").foregroundStyle(VelvetColor.accent)
                Text("\(lockedCount) more tasks in your plan today").font(.body.weight(.medium))
                Spacer()
                Text("Unlock").font(.subheadline.weight(.semibold)).foregroundStyle(VelvetColor.accent)
            }
            .foregroundStyle(VelvetColor.ink)
            .padding(14)
            .background(VelvetColor.blush.opacity(0.6), in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }

    private var addRow: some View {
        HStack(spacing: 8) {
            TextField("+ Add your own task", text: $draft)
                .focused($addFocused)
                .submitLabel(.done)
                .onSubmit(add)
                .onChange(of: addFocused) { _, focused in
                    // Own tasks are Pro: free users see the paywall instead of a keyboard they can't use.
                    guard focused, !Pro.isActive else { return }
                    addFocused = false
                    PaywallService.shared.gate(.taskLimit) { addFocused = true }
                }
                .padding(.horizontal, 14).frame(height: 48)
                .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(VelvetColor.rose, style: StrokeStyle(lineWidth: 1.5, dash: [5])))
            Button("Add", action: add)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 16).frame(height: 48)
                .background(VelvetColor.accent, in: RoundedRectangle(cornerRadius: 16))
                .foregroundStyle(.white)
                .disabled(draft.trimmingCharacters(in: .whitespaces).isEmpty)
        }
    }

    // MARK: Actions

    private func toggle(_ task: DayTask) {
        if let existing = done.first(where: { $0.dayKey == key && $0.taskID == task.id }) {
            context.delete(existing)
        } else {
            context.insert(DoneTask(dayKey: key, taskID: task.id))
            AppAnalytics.shared.log(.taskDone, ["task": task.isCustom ? "custom" : task.id])
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
        try? context.save()
        WidgetSync.publish(context)
        if doneCount == visible.count, !visible.isEmpty {
            AppAnalytics.shared.log(.dayComplete, ["count": visible.count])
            Pro.happyMoment("dayComplete")
        }
        offerAfterStreak()
    }

    private func add() {
        let title = draft.trimmingCharacters(in: .whitespaces)
        addFocused = false
        guard !title.isEmpty else { return }
        PaywallService.shared.gate(.taskLimit) {
            context.insert(CustomTask(title: title, dayKey: key))
            try? context.save()
            WidgetSync.publish(context)
            AppAnalytics.shared.log(.customTaskAdded)
            draft = ""
            addFocused = false
        }
    }

    private func deleteCustom(_ task: DayTask) {
        guard let item = custom.first(where: { "custom-" + $0.id.uuidString == task.id }) else { return }
        context.delete(item)
        try? context.save()
        WidgetSync.publish(context)
    }

    /// The `streak_7` offer: free users only, at most once a week.
    private func offerAfterStreak() {
        guard !isPro, streak >= 7 else { return }
        let week: TimeInterval = 7 * 24 * 3_600
        guard Date.now.timeIntervalSince1970 - lastStreakOffer > week else { return }
        lastStreakOffer = Date.now.timeIntervalSince1970
        PaywallService.shared.gate(.streak7) {}
    }
}
