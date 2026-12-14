import SliceUI
import SwiftData
import SwiftUI
import VelvetKit

/// Me › Add widgets: her real widgets (drawn with her own data) and how to add them to the Home Screen
/// and the Lock Screen. iOS has no button that adds a widget for her, so the steps matter.
struct WidgetGuideView: View {
    enum Place: String, CaseIterable, Identifiable {
        case home = "Home Screen", lock = "Lock Screen"
        var id: String { rawValue }
    }

    @Environment(\.modelContext) private var context
    @State private var place: Place = .home
    @State private var entry: VelvetEntry = .sample

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                Picker("Where", selection: $place) {
                    ForEach(Place.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)

                switch place {
                case .home:
                    WidgetHomePreview(entry: entry)
                    steps([
                        ("hand.tap", "Touch and hold an empty spot on your Home Screen until the apps jiggle."),
                        ("plus.circle", "Tap Edit in the top corner, then Add Widget."),
                        ("magnifyingglass", "Search for Velvet Era, pick a widget and a size, then tap Add Widget."),
                    ], tip: "Tick tasks right on Today's list. They're saved in the app the next time you open it.")
                case .lock:
                    LockScreenPreview(entry: entry)
                    steps([
                        ("hand.tap", "Touch and hold your Lock Screen, then tap Customize."),
                        ("lock", "Choose Lock Screen, then tap the space under the clock, or the line above it."),
                        ("flame", "Pick Velvet Era: the streak ring, your next task, or a one-line streak."),
                    ], tip: "StandBy: turn your iPhone on its side while it charges to see your streak ring.")
                }
            }
            .padding(.horizontal, 20).padding(.vertical, 16)
            .readableColumn(560)
        }
        .background(VelvetColor.bg)
        .navigationTitle("Add widgets")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { entry = WidgetSync.previewEntry(context) }
    }

    private func steps(_ items: [(String, String)], tip: String) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(Array(items.enumerated()), id: \.offset) { i, item in
                HStack(alignment: .top, spacing: 12) {
                    Text("\(i + 1)")
                        .font(.subheadline.weight(.bold)).foregroundStyle(.white)
                        .frame(width: 26, height: 26)
                        .background(VelvetColor.accent, in: Circle())
                    Text(item.1).font(.subheadline).foregroundStyle(VelvetColor.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    Image(systemName: item.0).foregroundStyle(VelvetColor.accent)
                }
            }
            Divider()
            Label {
                Text(tip).font(.footnote).foregroundStyle(VelvetColor.muted).fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: "sparkles").foregroundStyle(VelvetColor.accent)
            }
        }
        .padding(16)
        .background(VelvetColor.card, in: RoundedRectangle(cornerRadius: 18))
    }
}

// MARK: - Previews of the real widgets

/// A widget-sized tile: the widget's own content on its own background, not tappable.
struct WidgetTile<Content: View, Background: View>: View {
    let width: CGFloat
    let height: CGFloat
    var padded = true
    @ViewBuilder let content: Content
    @ViewBuilder let background: Background

    var body: some View {
        content
            .padding(padded ? 14 : 0)
            .frame(width: width, height: height)
            .background(background)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .shadow(color: WColor.ink.opacity(0.10), radius: 12, y: 5)
            .allowsHitTesting(false)
    }
}

/// Today's list (medium) above the streak ring and the era card (small), at iPhone widget sizes.
struct WidgetHomePreview: View {
    let entry: VelvetEntry
    private let small: CGFloat = 158
    private let wide: CGFloat = 338

    var body: some View {
        VStack(spacing: 18) {
            WidgetTile(width: wide, height: small) {
                TodayListContent(entry: entry, large: false)
            } background: { WColor.bg }
            HStack(spacing: 22) {
                WidgetTile(width: small, height: small) {
                    StreakSmallContent(entry: entry)
                } background: { WColor.bg }
                WidgetTile(width: small, height: small, padded: false) {
                    EraContent(entry: entry, small: true)
                } background: { EraBackground(entry: entry) }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Preview of the Velvet Era widgets: today's list, your streak and your era")
    }
}

/// A Lock Screen with the three Lock Screen widgets on it.
struct LockScreenPreview: View {
    let entry: VelvetEntry

    var body: some View {
        VStack(spacing: 2) {
            StreakInlineContent(entry: entry)
                .font(.system(size: 15, weight: .semibold))
                .lineLimit(1)
            Text(clock)
                .font(.system(size: 84, weight: .bold, design: .rounded))
                .monospacedDigit()
                .minimumScaleFactor(0.7)
                .lineLimit(1)
            HStack(spacing: 12) {
                StreakCircularContent(entry: entry)
                    .tint(.white)
                    .frame(width: 62, height: 62)
                    .background(.white.opacity(0.18), in: Circle())
                StreakRectangularContent(entry: entry)
                    .frame(width: 170, height: 62, alignment: .leading)
                    .padding(.horizontal, 10)
                    .background(.white.opacity(0.18), in: RoundedRectangle(cornerRadius: 14))
            }
            .padding(.top, 10)
            Spacer(minLength: 0)
        }
        .foregroundStyle(.white)
        .padding(.top, 34).padding(.horizontal, 18)
        .frame(width: 300, height: 310)
        .background(wallpaper)
        .clipShape(RoundedRectangle(cornerRadius: 40, style: .continuous))
        .shadow(color: WColor.ink.opacity(0.18), radius: 16, y: 8)
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Preview of the Velvet Era Lock Screen widgets")
    }

    /// The time as a Lock Screen shows it (no AM/PM); 9:41 in App Store screenshots.
    private var clock: String {
        if Demo.isOn { return "9:41" }
        return Date.now.formatted(.dateTime.hour(.defaultDigits(amPM: .omitted)).minute())
    }

    @ViewBuilder private var wallpaper: some View {
        if let image = entry.photo.flatMap(UIImage.init(data:)) {
            ZStack {
                Image(uiImage: image).resizable().scaledToFill()
                Color.black.opacity(0.35)
            }
        } else {
            LinearGradient(colors: [WColor.accent, WColor.ink], startPoint: .top, endPoint: .bottom)
        }
    }
}

/// The one-time "New: widgets" card on Today.
struct WidgetNewsCard: View {
    let open: () -> Void
    let close: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "square.grid.2x2.fill")
                .font(.title3).foregroundStyle(VelvetColor.accent)
            VStack(alignment: .leading, spacing: 2) {
                Text("New: Velvet Era widgets").font(.subheadline.weight(.semibold))
                Text("Your list and streak on your Home Screen and Lock Screen.")
                    .font(.caption).foregroundStyle(VelvetColor.muted)
                    .fixedSize(horizontal: false, vertical: true)
                Button("See how", action: open)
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

/// App Store screenshot: the Lock Screen and the Home Screen widgets together.
struct WidgetShowcase: View {
    @Environment(\.modelContext) private var context
    @State private var entry: VelvetEntry = .sample

    var body: some View {
        GeometryReader { geo in
            // Drawn at iPhone widget size (about 340 x 690 pt), then scaled to fill the screen.
            let scale = min(geo.size.width / 380, geo.size.height / 720)
            VStack(spacing: 28) {
                LockScreenPreview(entry: entry)
                WidgetHomePreview(entry: entry)
            }
            .scaleEffect(scale)
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .background(
            RadialGradient(colors: [WColor.blush, WColor.bg], center: .top, startRadius: 40, endRadius: 700)
                .ignoresSafeArea())
        .onAppear { entry = WidgetSync.previewEntry(context) }
    }
}
