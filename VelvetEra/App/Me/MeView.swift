import SliceAnalytics
import SlicePurchases
import SliceUI
import SwiftData
import SwiftUI
import VelvetKit

/// Me: her plan settings first, then the standard settings (subscription, help, legal).
struct MeView: View {
    @Bindable var profile: Profile
    @Environment(\.modelContext) private var context
    @State private var editingAudit = false

    private var reminderTime: Binding<Date> {
        Binding(
            get: { Calendar.current.date(from: DateComponents(hour: profile.reminderHour, minute: profile.reminderMinute)) ?? .now },
            set: {
                let c = Calendar.current.dateComponents([.hour, .minute], from: $0)
                profile.reminderHour = c.hour ?? 8
                profile.reminderMinute = c.minute ?? 0
                rescheduleReminder()
            })
    }

    var body: some View {
        StandardSettings(
            app: Pro.app,
            purchases: SettingsPurchases(
                isPremium: { PurchaseManager.shared.isPremium },
                restore: { await PurchaseManager.shared.restore() },
                upgrade: { PaywallService.shared.gate(.settingsUpgrade) {} },
                premiumText: "Your full year plan is unlocked.",
                plansText: "Free: your audit, era, era card, vision board and 3 tasks a day. Pro: the full plan, every task, closet and capsule.",
                billingText: "Cancel anytime in Settings › Apple Account › Subscriptions.",
                diagnostics: { await PurchaseManager.shared.diagnostics() }),
            analytics: SettingsAnalytics(
                isOn: { AppAnalytics.shared.isEnabled },
                setOn: { AppAnalytics.shared.setConsent($0) }),
            help: SettingsHelp(
                faqs: [
                    .init("When do the other quarters open?", "Q1 opens when you start. Q2 opens on 1 April, Q3 on 1 July and Q4 on 1 October."),
                    .init("Are my photos uploaded?", "No. Your vision board and closet photos stay on this device."),
                    .init("How do I cancel?", "Open Settings › Apple Account › Subscriptions and choose Velvet Era."),
                    .init("Can I change my era?", "Yes, in Me › Your plan. Your tasks update straight away."),
                ],
                reportTopics: ["My plan", "Tasks", "Closet", "Billing", "Something else"],
                reportFooter: "We reply within 24 hours."),
            share: SettingsShare(message: "I'm planning my 2027 era with Velvet Era: \(AppLinks.appStore.absoluteString)")
        ) {
            GroupedSection(header: "Your plan") {
                LabeledContent("Era") {
                    // A menu with a one-line label: long era names shrink instead of wrapping under the row.
                    Menu {
                        Picker("Era", selection: $profile.eraID) {
                            ForEach(Era.all) { Text($0.name).tag($0.id) }
                            if !profile.customEra.isEmpty { Text(profile.customEra).tag(Era.custom) }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(profile.era.name)
                                .lineLimit(1).minimumScaleFactor(0.7)
                            Image(systemName: "chevron.up.chevron.down").font(.caption2.weight(.semibold))
                        }
                        .foregroundStyle(VelvetColor.accent)
                    }
                    .accessibilityLabel("Era")
                    .accessibilityValue(profile.era.name)
                }
                .padding(.horizontal, 16).padding(.vertical, 8)
                RowDivider()
                LabeledContent("Time a day") {
                    Picker("Time a day", selection: $profile.timeRaw) {
                        ForEach(DailyTime.allCases) { Text("\($0.rawValue) min").tag($0.rawValue) }
                    }
                    .labelsHidden()
                }
                .padding(.horizontal, 16).padding(.vertical, 8)
                RowDivider()
                LabeledContent("Skin type") {
                    Picker("Skin type", selection: $profile.skinRaw) {
                        ForEach(SkinType.allCases) { Text($0.title).tag($0.rawValue) }
                    }
                    .labelsHidden()
                }
                .padding(.horizontal, 16).padding(.vertical, 8)
                RowDivider()
                Button { editingAudit = true } label: {
                    Row(icon: "slider.horizontal.3", title: "Redo my life audit", showsChevron: true)
                }
                .buttonStyle(.plain)
            }
            GroupedSection(header: "Widgets") {
                NavigationLink { WidgetGuideView() } label: {
                    Row(icon: "square.grid.2x2", title: "Add widgets", showsChevron: true)
                }
                .buttonStyle(.plain)
            }
            GroupedSection(header: "Reminder") {
                Toggle("Daily reminder", isOn: Binding(get: { profile.remindersOn }, set: { on in
                    profile.remindersOn = on
                    if on {
                        Task { if await Reminders.requestPermission() { rescheduleReminder() } else { profile.remindersOn = false } }
                    } else {
                        Reminders.cancelDaily()
                    }
                }))
                .padding(.horizontal, 16).padding(.vertical, 8)
                if profile.remindersOn {
                    RowDivider()
                    DatePicker("Time", selection: reminderTime, displayedComponents: .hourAndMinute)
                        .padding(.horizontal, 16).padding(.vertical, 8)
                }
            }
            #if DEBUG
            DebugTestSection()
            #endif
        }
        .readableColumn(720)
        .background(VelvetColor.bg)
        .navigationTitle("Me")
        .onDisappear { try? context.save() }
        .sheet(isPresented: $editingAudit) { AuditEditor(profile: profile) }
    }

    private func rescheduleReminder() {
        guard profile.remindersOn else { return }
        Reminders.scheduleDaily(hour: profile.reminderHour, minute: profile.reminderMinute, name: profile.name)
    }
}

struct AuditEditor: View {
    @Bindable var profile: Profile
    @Environment(\.dismiss) private var dismiss
    @State private var scores: [LifeArea: Int] = [:]

    var body: some View {
        NavigationStack {
            Form {
                ForEach(LifeArea.allCases) { area in
                    VStack(alignment: .leading) {
                        HStack { Text(area.title); Spacer(); Text("\(scores[area] ?? 5)").bold() }
                        Slider(value: Binding(get: { Double(scores[area] ?? 5) }, set: { scores[area] = Int($0.rounded()) }), in: 1...10, step: 1)
                    }
                }
            }
            .navigationTitle("Life audit")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { profile.scores = scores; dismiss() } }
            }
            .onAppear { scores = profile.scores }
        }
    }
}
