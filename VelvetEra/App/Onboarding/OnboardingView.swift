import SliceAnalytics
import SlicePurchases
import SliceUI
import SwiftData
import SwiftUI
import VelvetKit

/// About 10 screens and 90 seconds, with the price shown on the first one (build doc › Onboarding).
struct OnboardingView: View {
    var onDone: () -> Void

    @Environment(\.modelContext) private var context
    @State private var step = Demo.onboardingStep
    @State private var name = Demo.isOn ? "Maya" : ""
    @State private var ageRange = "25-34"
    @State private var scores: [LifeArea: Int] = Demo.isOn ? Demo.scores : Dictionary(uniqueKeysWithValues: LifeArea.allCases.map { ($0, 5) })
    @State private var eraID = Demo.isOn ? Demo.eraID : Era.all[0].id
    @State private var customEra = ""
    @State private var skin: SkinType = .normal
    @State private var routine: RoutineLevel = .basic
    @State private var time: DailyTime = .fifteen
    @State private var reminder = Calendar.current.date(from: DateComponents(hour: 8)) ?? .now
    @State private var building = 0.0

    private let count = 9
    private var focus: [LifeArea] { PlanInputs(scores: scores).focusAreas }
    private var priceLine: String {
        PurchaseManager.shared.plans.first(where: \.isYearly).map { String(localized: "Full plan from \($0.price)/year") }
            ?? String(localized: "Full plan with a yearly subscription")
    }

    var body: some View {
        OnboardingShell(step: step, of: count - 1, showsProgress: false) {
            VStack(alignment: .leading, spacing: 16) {
                if step > 0 { OnboardingDots(step: step, count: count - 1) }
                switch step {
                case 0: welcome
                case 1: about
                case 2: audit
                case 3: result
                case 4: era
                case 5: skinStep
                case 6: timeStep
                case 7: reminderStep
                default: buildingStep
                }
            }
            .readableColumn(560)
        } footer: {
            VStack(spacing: 8) { footer }.readableColumn(560)
        }
        .background(VelvetColor.bg.ignoresSafeArea())
        .task { await PurchaseManager.shared.loadPlans() }
        .onChange(of: step) { _, s in AppAnalytics.shared.log(.onboardingStep, ["step": s]) }
    }

    // MARK: Steps

    private var welcome: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Velvet Era").font(.velvetItalic(17)).foregroundStyle(VelvetColor.accent)
            Text("Plan your\n2027 rebrand.").font(.velvetTitle(40)).foregroundStyle(VelvetColor.ink)
            Text("Rate your life, pick your era, and get a year plan with a short list for every day.")
                .foregroundStyle(VelvetColor.muted)
            VStack(alignment: .leading, spacing: 12) {
                stepLine(1, "A 2-minute life audit")
                stepLine(2, "Your era for the year")
                stepLine(3, "A plan, quarter by quarter")
            }
            .padding(.top, 8)
            Text(priceLine).font(.footnote).foregroundStyle(VelvetColor.muted).padding(.top, 8)
        }
    }

    private func stepLine(_ n: Int, _ text: LocalizedStringKey) -> some View {
        HStack(spacing: 12) {
            Text("\(n)").font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                .frame(width: 28, height: 28).background(VelvetColor.accent, in: Circle())
            Text(text).foregroundStyle(VelvetColor.ink)
        }
    }

    private var about: some View {
        VStack(alignment: .leading, spacing: 18) {
            OnboardingTitle("First, about you")
            OnboardingLead("Just your first name. No birthday needed.")
            OnboardingField("First name") {
                TextField("Your name", text: $name).textContentType(.givenName).submitLabel(.done)
            }
            Text("Age").font(.subheadline.weight(.semibold)).foregroundStyle(VelvetColor.ink)
            HStack {
                ForEach(["Under 18", "18-24", "25-34", "35+"], id: \.self) { r in
                    ChoiceChip(title: r, isOn: ageRange == r) { ageRange = r }
                }
            }
        }
    }

    private var audit: some View {
        VStack(alignment: .leading, spacing: 14) {
            OnboardingTitle("Rate your life right now")
            OnboardingLead("1 is \"needs work\", 10 is \"thriving\". Be honest: only you see this.")
            ForEach(LifeArea.allCases) { area in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Label(area.title, systemImage: area.symbol).foregroundStyle(VelvetColor.ink)
                        Spacer()
                        Text("\(scores[area] ?? 5)").font(.headline).foregroundStyle(VelvetColor.accent)
                    }
                    Slider(value: Binding(get: { Double(scores[area] ?? 5) }, set: { scores[area] = Int($0.rounded()) }),
                           in: 1...10, step: 1)
                        .accessibilityLabel(area.title)
                }
                .padding(12)
                .background(VelvetColor.card, in: RoundedRectangle(cornerRadius: 14))
            }
        }
    }

    private var result: some View {
        VStack(alignment: .leading, spacing: 18) {
            OnboardingTitle("Your 3 focus areas")
            OnboardingLead("Your plan starts here. Everything else keeps ticking over.")
            ForEach(Array(focus.enumerated()), id: \.element) { i, area in
                HStack(spacing: 14) {
                    Image(systemName: area.symbol).font(.title3).foregroundStyle(VelvetColor.accent)
                        .frame(width: 44, height: 44).background(VelvetColor.blush, in: Circle())
                    VStack(alignment: .leading) {
                        Text(area.title).font(.headline).foregroundStyle(VelvetColor.ink)
                        Text("Score \(scores[area] ?? 5)/10 · focus \(i + 1)").font(.subheadline).foregroundStyle(VelvetColor.muted)
                    }
                }
            }
        }
    }

    private var era: some View {
        VStack(alignment: .leading, spacing: 14) {
            OnboardingTitle("Pick your era")
            OnboardingLead("Who are you becoming in 2027?")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(Era.all) { e in
                    Button { eraID = e.id } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Image(systemName: e.symbol).foregroundStyle(VelvetColor.accent)
                            Text(e.name).font(.system(.subheadline, design: .serif).weight(.semibold))
                                .foregroundStyle(VelvetColor.ink).multilineTextAlignment(.leading)
                            Text(e.line).font(.caption).foregroundStyle(VelvetColor.muted).multilineTextAlignment(.leading)
                        }
                        .frame(maxWidth: .infinity, minHeight: 120, alignment: .topLeading)
                        .padding(12)
                        .background(eraID == e.id ? VelvetColor.blush : VelvetColor.card, in: RoundedRectangle(cornerRadius: 16))
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(eraID == e.id ? VelvetColor.accent : .clear, lineWidth: 2))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(eraID == e.id ? .isSelected : [])
                }
            }
            OnboardingField("Or name your own") {
                TextField("e.g. Main character era", text: $customEra)
                    .onChange(of: customEra) { _, v in if !v.isEmpty { eraID = Era.custom } }
            }
        }
    }

    private var skinStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            OnboardingTitle("Your skin")
            OnboardingLead("For your morning and evening routine. Steps only, no products to buy.")
            Text("Skin type").font(.subheadline.weight(.semibold)).foregroundStyle(VelvetColor.ink)
            HStack { ForEach(SkinType.allCases) { s in ChoiceChip(title: s.title, isOn: skin == s) { skin = s } } }
            Text("Your routine today").font(.subheadline.weight(.semibold)).foregroundStyle(VelvetColor.ink)
            ForEach(RoutineLevel.allCases) { r in
                OnboardingChoice(icon: r == .none ? "circle" : (r == .basic ? "circle.lefthalf.filled" : "circle.fill"),
                                 title: Text(r.title), detail: r == .none ? Text("We start you with: \(SkincareRoutine.morning(skin, .basic))") : Text(SkincareRoutine.morning(skin, r)),
                                 isSelected: routine == r) { routine = r }
            }
        }
    }

    private var timeStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            OnboardingTitle("How much time a day?")
            OnboardingLead("You can change this any time in Me.")
            ForEach(DailyTime.allCases) { t in
                OnboardingChoice(icon: "clock", title: Text("\(t.rawValue) minutes"),
                                 detail: Text("\(t.taskCount) small tasks a day"),
                                 isSelected: time == t) { time = t }
            }
        }
    }

    private var reminderStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            OnboardingTitle("When should we remind you?")
            OnboardingLead("One gentle note a day when your list is ready.")
            DatePicker("Reminder time", selection: $reminder, displayedComponents: .hourAndMinute)
                .datePickerStyle(.wheel).labelsHidden()
                .frame(maxWidth: .infinity)
        }
    }

    private var buildingStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            OnboardingTitle("Building your plan…")
            ProgressBar(value: building)
            VStack(alignment: .leading, spacing: 10) {
                buildLine("Focus: \(focus.map(\.title).joined(separator: ", "))", at: 0.25)
                buildLine("Era: \(Era.named(eraID, custom: customEra).name)", at: 0.5)
                buildLine("Q1: Reset & routines", at: 0.75)
                buildLine("Your first day's list", at: 1)
            }
        }
        .task {
            building = 0
            for i in 1...4 {
                try? await Task.sleep(for: .milliseconds(650))
                withAnimation { building = Double(i) / 4 }
            }
        }
    }

    private func buildLine(_ text: String, at threshold: Double) -> some View {
        Label(text, systemImage: building >= threshold ? "checkmark.circle.fill" : "circle")
            .foregroundStyle(building >= threshold ? VelvetColor.ink : VelvetColor.muted)
    }

    // MARK: Footer

    @ViewBuilder private var footer: some View {
        switch step {
        case 7:
            VStack(spacing: 10) {
                Button("Remind me") {
                    Task {
                        if await Reminders.requestPermission() {
                            let c = Calendar.current.dateComponents([.hour, .minute], from: reminder)
                            Reminders.scheduleDaily(hour: c.hour ?? 8, minute: c.minute ?? 0, name: name)
                            remindersOn = true
                        }
                        step += 1
                    }
                }
                .buttonStyle(.primary)
                Button("Not now") { step += 1 }.buttonStyle(.ghost)
            }
        case count - 1:
            Button("See my plan") { finish() }
                .buttonStyle(.primary)
                .disabled(building < 1)
        default:
            Button(step == 0 ? "Start" : "Continue") {
                if step == 2 { AppAnalytics.shared.log(.auditDone, ["focus": focus.map(\.rawValue).joined(separator: ",")]) }
                if step == 4 { AppAnalytics.shared.log(.eraPicked, ["era": eraID]) }
                withAnimation { step += 1 }
            }
            .buttonStyle(.primary)
        }
    }

    @State private var remindersOn = false

    private func finish() {
        let p = Profile()
        p.name = name.trimmingCharacters(in: .whitespaces)
        p.ageRange = ageRange
        p.scores = scores
        p.eraID = eraID
        p.customEra = customEra
        p.skinRaw = skin.rawValue
        p.routineRaw = routine.rawValue
        p.timeRaw = time.rawValue
        let c = Calendar.current.dateComponents([.hour, .minute], from: reminder)
        p.reminderHour = c.hour ?? 8
        p.reminderMinute = c.minute ?? 0
        p.remindersOn = remindersOn
        p.startedAt = .now
        context.insert(p)
        try? context.save()
        // The paywall shows over the finished plan; closing it leads to free mode.
        PaywallService.shared.gate(.onboardingEnd, onFinished: { onDone() }) {}
    }
}
