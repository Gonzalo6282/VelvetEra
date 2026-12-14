import PhotosUI
import SliceAnalytics
import SlicePurchases
import SwiftData
import SwiftUI
import UIKit
import VelvetKit

/// Vision board: photos from the camera roll in 5 sections, her closet, and this week's line.
struct BoardView: View {
    @Bindable var profile: Profile

    @Environment(\.modelContext) private var context
    @Query(sort: \BoardPhoto.createdAt) private var photos: [BoardPhoto]
    @Query(sort: \ClosetItem.createdAt) private var closet: [ClosetItem]
    @Query private var choices: [OutfitChoice]
    @State private var pickingFor: BoardSection?
    @State private var pickerItem: PhotosPickerItem?
    @State private var showCloset = false
    @State private var showCapsule = false
    @State private var editingLine = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Vision board").font(.subheadline).foregroundStyle(VelvetColor.muted)
                        Text("Her, in \(String(profile.calendar.year))").font(.velvetTitle()).foregroundStyle(VelvetColor.ink)
                    }
                    Spacer()
                    EraCardShareButton(profile: profile)
                }
                .padding(.top, 16)
                grid
                closetCard
                Button { editingLine = true } label: {
                    Card {
                        Text("This week's line").font(.caption).foregroundStyle(VelvetColor.muted)
                        Text("\u{201C}\(profile.boardLine)\u{201D}").font(.velvetItalic(17)).foregroundStyle(VelvetColor.ink)
                            .multilineTextAlignment(.leading)
                    }
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20).padding(.bottom, 24)
            .readableColumn()
        }
        .background(VelvetColor.bg)
        .toolbar(.hidden, for: .navigationBar)
        .photosPicker(isPresented: Binding(get: { pickingFor != nil }, set: { if !$0 && pickerItem == nil { pickingFor = nil } }),
                      selection: $pickerItem, matching: .images)
        .onChange(of: pickerItem) { _, item in
            guard let item, let section = pickingFor else { return }
            Task {
                let data = try? await item.loadTransferable(type: Data.self).flatMap(ClosetResetView.shrink)
                if let old = photos.first(where: { $0.sectionRaw == section.rawValue }) { context.delete(old) }
                context.insert(BoardPhoto(section: section, photo: data))
                try? context.save()
                WidgetSync.publish(context, photoChanged: true)
                pickerItem = nil
                pickingFor = nil
            }
        }
        .alert("This week's line", isPresented: $editingLine) {
            TextField("A line to live by", text: $profile.boardLine)
            Button("Save") { try? context.save(); WidgetSync.publish(context) }
        }
        .sheet(isPresented: $showCloset) { NavigationStack { ClosetResetView(profile: profile) } }
        .sheet(isPresented: $showCapsule) { NavigationStack { CapsuleView(profile: profile) } }
    }

    private var grid: some View {
        Grid(horizontalSpacing: 10, verticalSpacing: 10) {
            GridRow {
                tile(.style).frame(height: 210).gridCellUnsizedAxes([])
                VStack(spacing: 10) { tile(.wellness).frame(height: 100); tile(.career).frame(height: 100) }
            }
            GridRow {
                tile(.social).frame(height: 100)
                tile(.home).frame(height: 100)
            }
        }
    }

    private func tile(_ section: BoardSection) -> some View {
        Button { pickingFor = section } label: {
            ZStack(alignment: .bottomLeading) {
                if let data = photos.first(where: { $0.sectionRaw == section.rawValue })?.photo, let img = UIImage(data: data) {
                    FillPhoto(image: img)
                } else {
                    (section == .style ? VelvetColor.rose : (section == .career || section == .social ? VelvetColor.sand : VelvetColor.blush))
                    Image(systemName: "photo.badge.plus").foregroundStyle(VelvetColor.muted).frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                Text(section.title).font(.caption.weight(.semibold)).foregroundStyle(VelvetColor.ink)
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(.white.opacity(0.85), in: Capsule()).padding(8)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(section.title). Choose a photo")
    }

    private var closetCard: some View {
        Card(padding: 14) {
            HStack {
                Text("My closet").font(.system(.headline, design: .serif))
                Spacer()
                Button("Open closet →") { PaywallService.shared.gate(.quarterLocked) { showCloset = true } }
                    .font(.caption.weight(.semibold)).foregroundStyle(VelvetColor.accent)
            }
            HStack(spacing: 6) {
                ForEach(closet.prefix(5)) { PiecePhoto(item: $0).frame(height: 40) }
                if closet.count > 5 || closet.isEmpty {
                    Text(closet.isEmpty ? "Add pieces" : "+\(closet.count - 5)")
                        .font(.caption2).foregroundStyle(VelvetColor.muted)
                        .frame(maxWidth: .infinity).frame(height: 40)
                        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(VelvetColor.rose, style: StrokeStyle(lineWidth: 1.5, dash: [4])))
                }
            }
            Button {
                PaywallService.shared.gate(.quarterLocked) { showCapsule = true }
            } label: {
                let gaps = CapsuleBuilder.gaps(in: closet.map(\.piece))
                Text("Era capsule · \(choices.filter(\.kept).count) of 30 outfits kept" + (gaps.isEmpty ? "" : " · wishlist: " + gaps.prefix(2).joined(separator: ", ").lowercased()) + " →")
                    .font(.caption).foregroundStyle(VelvetColor.muted).multilineTextAlignment(.leading)
            }
            .buttonStyle(.plain)
        }
    }
}

/// The shareable "my 2027 era" card (1080 × 1920), the app's main word-of-mouth loop.
struct EraCardShareButton: View {
    let profile: Profile
    @State private var image: Image?

    var body: some View {
        Group {
            if let image {
                ShareLink(item: image, preview: SharePreview("My \(String(profile.calendar.year)) era", image: image)) {
                    Label("Share era", systemImage: "square.and.arrow.up")
                }
                .simultaneousGesture(TapGesture().onEnded {
                    AppAnalytics.shared.log(.eraCardShared, ["era": profile.eraID])
                    Pro.happyMoment("eraCardShared")
                })
            } else {
                ProgressView()
            }
        }
        .font(.caption.weight(.semibold))
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(VelvetColor.card, in: Capsule())
        .foregroundStyle(VelvetColor.accent)
        .task(id: profile.eraID + profile.customEra) { render() }
    }

    private func render() {
        let renderer = ImageRenderer(content: EraCard(profile: profile).frame(width: 1080, height: 1920))
        renderer.scale = 1
        if let ui = renderer.uiImage { image = Image(uiImage: ui) }
    }
}

struct EraCard: View {
    let profile: Profile

    var body: some View {
        ZStack {
            LinearGradient(colors: profile.era.palette.prefix(2).map { Color(hex: $0) }, startPoint: .top, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 40) {
                Text("my \(String(profile.calendar.year)) era").font(.system(size: 60, design: .serif).italic())
                Text(profile.era.name).font(.system(size: 120, weight: .semibold, design: .serif))
                Text(profile.era.line).font(.system(size: 52))
                VStack(alignment: .leading, spacing: 20) {
                    ForEach(profile.inputs.focusAreas) { Text("· \($0.title.lowercased())").font(.system(size: 52)) }
                }
                Spacer()
                Text("velvet era").font(.system(size: 44, design: .serif).italic())
            }
            .foregroundStyle(VelvetColor.ink)
            .padding(110)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}
