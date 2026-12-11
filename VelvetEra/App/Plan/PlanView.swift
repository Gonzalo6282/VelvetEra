import SlicePurchases
import SwiftUI
import VelvetKit

/// The year in four quarters. Q1 opens on day one; the others on 1 April, 1 July and 1 October.
struct PlanView: View {
    let profile: Profile

    @State private var notYet: Quarter?
    @State private var showCloset = false
    @State private var showCapsule = false

    private var calendar: PlanCalendar { profile.calendar }
    private var current: Quarter { calendar.current(on: .now) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Your \(String(calendar.year))").font(.subheadline).foregroundStyle(VelvetColor.muted)
                    Text(profile.era.name).font(.velvetTitle()).foregroundStyle(VelvetColor.ink)
                    Text("Focus: " + profile.inputs.focusAreas.map { $0.title.lowercased() }.joined(separator: " · "))
                        .font(.subheadline).foregroundStyle(VelvetColor.muted)
                }
                .padding(.top, 16)
                ForEach(Quarter.allCases) { q in
                    if calendar.isOpen(q, on: .now) { openCard(q) } else { lockedCard(q) }
                }
            }
            .padding(.horizontal, 20).padding(.bottom, 24)
            .readableColumn()
        }
        .background(VelvetColor.bg)
        .toolbar(.hidden, for: .navigationBar)
        .alert(item: $notYet) { q in
            Alert(title: Text("\(q.label) opens on \(calendar.opens(q).formatted(.dateTime.day().month(.wide)))"),
                  message: Text("Each quarter opens on schedule, so you focus on one thing at a time."))
        }
        .sheet(isPresented: $showCloset) { NavigationStack { ClosetResetView(profile: profile) } }
        .sheet(isPresented: $showCapsule) { NavigationStack { CapsuleView(profile: profile) } }
    }

    private func openCard(_ q: Quarter) -> some View {
        let isNow = q == current
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(q.label) · \(q.title)").font(.system(.title3, design: .serif).weight(.semibold))
                Spacer()
                if isNow { Text("Now").font(.caption.weight(.semibold)).foregroundStyle(VelvetColor.accent) }
            }
            Text(q.summary).font(.subheadline).foregroundStyle(VelvetColor.muted)
            if isNow {
                HStack(spacing: 10) {
                    ProgressBar(value: Double(calendar.week(on: .now)) / 13)
                    Text("Week \(calendar.week(on: .now)) of 13").font(.caption.weight(.semibold))
                }
            }
            if Pro.isActive {
                FlowChips(items: chips(for: q))
                if q == .q1 {
                    Button("Closet reset →") { showCloset = true }.buttonStyle(.small)
                } else if q == .q2 {
                    Button("Your era capsule →") { showCapsule = true }.buttonStyle(.small)
                }
            } else {
                Button("Unlock your \(q.label) plan") { PaywallService.shared.gate(.quarterLocked) {} }
                    .buttonStyle(.small)
            }
        }
        .foregroundStyle(VelvetColor.ink)
        .padding(18)
        .background(VelvetColor.card, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(isNow ? VelvetColor.accent : .clear, lineWidth: 2))
    }

    private func lockedCard(_ q: Quarter) -> some View {
        Button {
            if Pro.isActive { notYet = q } else { PaywallService.shared.gate(.quarterLocked) {} }
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "lock").foregroundStyle(VelvetColor.muted)
                VStack(alignment: .leading, spacing: 3) {
                    Text("\(q.label) · \(q.title)").font(.system(.body, design: .serif).weight(.semibold))
                    Text("Opens \(calendar.opens(q).formatted(.dateTime.day().month(.wide)))").font(.caption).foregroundStyle(VelvetColor.muted)
                }
                Spacer()
            }
            .foregroundStyle(VelvetColor.ink)
            .padding(16)
            .background(VelvetColor.card, in: RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(.plain)
    }

    private func chips(for q: Quarter) -> [String] {
        let areas = profile.inputs.focusAreas
        var list = ["AM + PM skincare"] + areas.map { $0.title }
        switch q {
        case .q1: list += ["Sunday reset", "Money check", "Closet reset"]
        case .q2: list += ["Signature look", "Era capsule"]
        case .q3: list += ["Career goal", "Savings habit", "One trip"]
        case .q4: list += ["Year review", "Keep or drop"]
        }
        return list
    }
}


/// Chips that wrap onto new lines.
struct FlowChips: View {
    let items: [String]

    var body: some View {
        FlowLayout(spacing: 6) {
            ForEach(items, id: \.self) { Chip(text: $0) }
        }
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 320
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x + s.width > width, x > 0 { x = 0; y += rowHeight + spacing; rowHeight = 0 }
            x += s.width + spacing
            rowHeight = max(rowHeight, s.height)
        }
        return CGSize(width: width, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x + s.width > bounds.maxX, x > bounds.minX { x = bounds.minX; y += rowHeight + spacing; rowHeight = 0 }
            v.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(s))
            x += s.width + spacing
            rowHeight = max(rowHeight, s.height)
        }
    }
}
