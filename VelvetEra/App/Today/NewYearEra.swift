import SliceAnalytics
import SwiftData
import SwiftUI
import UIKit
import VelvetKit

/// "New year, new era" (1.2): in January of her plan year, a plan started in December gets a one-time
/// card on Today that opens the era picker, with her era card to share.
enum NewYear {
    /// True in January of the plan year, for a plan she started before 1 January.
    static func isEraMoment(_ profile: Profile, now: Date = .now, calendar: Calendar = .current) -> Bool {
        let year = profile.calendar.year
        guard let jan1 = calendar.date(from: DateComponents(year: year, month: 1, day: 1)),
              let feb1 = calendar.date(from: DateComponents(year: year, month: 2, day: 1)) else { return false }
        return profile.startedAt < jan1 && now >= jan1 && now < feb1
    }
}

/// The one-time card on Today, same look as the "New: widgets" card.
struct NewYearCard: View {
    let year: Int
    let open: () -> Void
    let close: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "sparkles")
                .font(.title3).foregroundStyle(VelvetColor.accent)
            VStack(alignment: .leading, spacing: 2) {
                Text("Q1 is open: pick your era for \(String(year))").font(.subheadline.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                Text("New year, new era. Keep yours or choose a fresh one.")
                    .font(.caption).foregroundStyle(VelvetColor.muted)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Pick my era", action: open)
                    .font(.caption.weight(.semibold)).foregroundStyle(VelvetColor.accent)
                    .padding(.top, 2)
            }
            Spacer(minLength: 0)
            Button(action: close) {
                Image(systemName: "xmark").font(.caption.weight(.bold)).foregroundStyle(VelvetColor.muted)
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("Close")
        }
        .foregroundStyle(VelvetColor.ink)
        .padding(.leading, 14).padding(.vertical, 6)
        .background(VelvetColor.blush, in: RoundedRectangle(cornerRadius: 16))
    }
}

/// The era picker from onboarding, as a sheet: tap an era, her tasks and widgets update, then share the card.
struct EraPickerSheet: View {
    @Bindable var profile: Profile
    @Environment(\.modelContext) private var context

    private var eras: [Era] {
        profile.customEra.isEmpty ? Era.all : Era.all + [Era.named(Era.custom, custom: profile.customEra)]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Who are you becoming in \(String(profile.calendar.year))?")
                    .font(.velvetTitle()).foregroundStyle(VelvetColor.ink)
                Text("Your tasks and widgets follow your era.")
                    .font(.subheadline).foregroundStyle(VelvetColor.muted)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(eras) { e in eraButton(e) }
                }
                HStack {
                    Text("Your \(String(profile.calendar.year)) era card").font(.subheadline.weight(.semibold))
                        .foregroundStyle(VelvetColor.ink)
                    Spacer()
                    EraCardShareButton(profile: profile)
                }
                .padding(14)
                .background(VelvetColor.blush, in: RoundedRectangle(cornerRadius: 16))
            }
            .padding(20)
            .readableColumn()
        }
        .background(VelvetColor.bg)
        .navigationTitle("Your era")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func eraButton(_ e: Era) -> some View {
        let selected = profile.eraID == e.id
        return Button { pick(e) } label: {
            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: e.symbol).foregroundStyle(VelvetColor.accent)
                Text(e.name).font(.system(.subheadline, design: .serif).weight(.semibold))
                    .foregroundStyle(VelvetColor.ink).multilineTextAlignment(.leading)
                Text(e.line).font(.caption).foregroundStyle(VelvetColor.muted).multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, minHeight: 120, alignment: .topLeading)
            .padding(12)
            .background(selected ? VelvetColor.blush : VelvetColor.card, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(selected ? VelvetColor.accent : .clear, lineWidth: 2))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func pick(_ e: Era) {
        guard profile.eraID != e.id else { return }
        profile.eraID = e.id
        try? context.save()
        WidgetSync.publish(context)
        AppAnalytics.shared.log(.eraPicked, ["era": e.id, "source": "new_year"])
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
}
