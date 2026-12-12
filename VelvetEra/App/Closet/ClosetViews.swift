import PhotosUI
import SliceAnalytics
import SliceUI
import SwiftData
import SwiftUI
import UIKit
import VelvetKit

/// A piece's photo, or a soft placeholder.
struct PiecePhoto: View {
    let item: ClosetItem?

    var body: some View {
        Group {
            if let data = item?.photo, let image = UIImage(data: data) {
                FillPhoto(image: image)
            } else {
                ZStack {
                    VelvetColor.sand
                    Image(systemName: "hanger").foregroundStyle(VelvetColor.muted)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .accessibilityLabel(item?.name ?? "Empty")
    }
}

/// Q1 task: sort keep / donate / sell, then add only your 12 favourite keeps.
struct ClosetResetView: View {
    @Bindable var profile: Profile

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \ClosetItem.createdAt) private var items: [ClosetItem]
    @State private var pickerItem: PhotosPickerItem?
    @State private var pendingPhoto: Data?
    @State private var newName = ""
    @State private var newCategory: ClosetCategory = .top
    @State private var showAdd = false
    @State private var showCapsule = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Q1 · Reset & routines").font(.subheadline).foregroundStyle(VelvetColor.muted)
                Text("Closet reset").font(.velvetTitle()).foregroundStyle(VelvetColor.ink)
                Text("Sort everything into three piles. Then add only your 12 favourite keeps. No need to photograph your whole closet.")
                    .foregroundStyle(VelvetColor.muted)
                HStack(spacing: 8) {
                    pile("Keep", count: $profile.keepCount)
                    pile("Donate", count: $profile.donateCount)
                    pile("Sell", count: $profile.sellCount)
                }
                HStack {
                    Text("Your 12 favourites").font(.system(.title3, design: .serif).weight(.semibold))
                    Spacer()
                    Text("\(items.count) of \(CapsuleBuilder.maxPieces) added").font(.subheadline.weight(.semibold)).foregroundStyle(VelvetColor.accent)
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                    ForEach(0..<CapsuleBuilder.maxPieces, id: \.self) { i in
                        if i < items.count { filled(items[i]) } else { emptySlot }
                    }
                }
                Card {
                    Text("Your era capsule").font(.headline)
                    Text("From 1 April we turn these pieces into about 30 outfits in your era's colours.")
                        .font(.subheadline).foregroundStyle(VelvetColor.muted)
                    Button("Preview the capsule →") { showCapsule = true }.buttonStyle(.small)
                }
            }
            .padding(20)
            .readableColumn()
        }
        .background(VelvetColor.bg)
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { try? context.save(); dismiss() } } }
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            Task {
                pendingPhoto = try? await item.loadTransferable(type: Data.self).flatMap(Self.shrink)
                pickerItem = nil
                showAdd = true
            }
        }
        .sheet(isPresented: $showAdd) { addSheet }
        .sheet(isPresented: $showCapsule) { NavigationStack { CapsuleView(profile: profile) } }
    }

    /// Tap the pile to add one; the − in the corner takes one away (shown once there's something to take).
    private func pile(_ title: String, count: Binding<Int>) -> some View {
        Button { count.wrappedValue += 1 } label: {
            VStack(spacing: 2) {
                Text("\(count.wrappedValue)").font(.velvetTitle(24))
                Text("\(title) +").font(.caption).foregroundStyle(VelvetColor.muted)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 12)
            .background(VelvetColor.card, in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .foregroundStyle(VelvetColor.ink)
        .overlay(alignment: .topLeading) {
            if count.wrappedValue > 0 {
                Button { count.wrappedValue -= 1 } label: {
                    Image(systemName: "minus")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(VelvetColor.accent)
                        .frame(width: 26, height: 26)
                        .background(VelvetColor.bg, in: Circle())
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Take one off \(title)")
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title): \(count.wrappedValue)")
        .accessibilityHint("Swipe up to add one, down to take one away")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: count.wrappedValue += 1
            case .decrement: if count.wrappedValue > 0 { count.wrappedValue -= 1 }
            @unknown default: break
            }
        }
    }

    private func filled(_ item: ClosetItem) -> some View {
        VStack(spacing: 4) {
            PiecePhoto(item: item).frame(height: 62)
            Text(item.name).font(.caption2).lineLimit(2).multilineTextAlignment(.center).foregroundStyle(VelvetColor.ink)
        }
        .padding(4)
        .frame(height: 96)
        .background(VelvetColor.card, in: RoundedRectangle(cornerRadius: 14))
        .contextMenu {
            Button("Remove", role: .destructive) { context.delete(item); try? context.save() }
        }
    }

    private var emptySlot: some View {
        PhotosPicker(selection: $pickerItem, matching: .images) {
            Image(systemName: "plus").font(.title2).foregroundStyle(VelvetColor.rose)
                .frame(maxWidth: .infinity).frame(height: 96)
                .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(VelvetColor.rose, style: StrokeStyle(lineWidth: 1.5, dash: [5])))
        }
        .accessibilityLabel("Add a piece")
        .disabled(items.count >= CapsuleBuilder.maxPieces)
    }

    private var addSheet: some View {
        NavigationStack {
            Form {
                if let data = pendingPhoto, let image = UIImage(data: data) {
                    Image(uiImage: image).resizable().scaledToFit().frame(maxHeight: 220).frame(maxWidth: .infinity)
                }
                TextField("Name (e.g. Cream knit)", text: $newName)
                Picker("Type", selection: $newCategory) {
                    ForEach(ClosetCategory.allCases) { Text($0.title).tag($0) }
                }
            }
            .navigationTitle("Add a piece")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { showAdd = false } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let name = newName.trimmingCharacters(in: .whitespaces)
                        context.insert(ClosetItem(name: name.isEmpty ? newCategory.title : name, category: newCategory, photo: pendingPhoto))
                        try? context.save()
                        AppAnalytics.shared.log(.closetPieceAdded, ["category": newCategory.rawValue])
                        newName = ""
                        pendingPhoto = nil
                        showAdd = false
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    /// Keeps photos small (about 800 px, JPEG): the closet only needs thumbnails.
    static func shrink(_ data: Data) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        let scale = min(1, 800 / max(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let resized = UIGraphicsImageRenderer(size: size).image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
        return resized.jpegData(compressionQuality: 0.8)
    }
}

/// Q2: outfits made by rules from her pieces; Keep or Skip each. Opens 1 April, preview before.
struct CapsuleView: View {
    @Bindable var profile: Profile

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \ClosetItem.createdAt) private var items: [ClosetItem]
    @Query private var choices: [OutfitChoice]

    private var outfits: [Outfit] { CapsuleBuilder.outfits(from: items.map(\.piece)) }
    private var decided: Set<String> { Set(choices.map(\.outfitID)) }
    private var next: Outfit? { outfits.first { !decided.contains($0.id) } }
    private var keptCount: Int { choices.filter(\.kept).count }
    private var isOpen: Bool { profile.calendar.isOpen(.q2, on: .now) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Q2 · Appearance & lifestyle").font(.subheadline).foregroundStyle(VelvetColor.muted)
                Text("Your era capsule").font(.velvetTitle()).foregroundStyle(VelvetColor.ink)
                HStack {
                    Text(profile.era.name.lowercased()).font(.velvetItalic()).foregroundStyle(VelvetColor.accent)
                    Spacer()
                    HStack(spacing: 4) {
                        ForEach(profile.era.palette, id: \.self) { Circle().fill(Color(hex: $0)).frame(width: 18, height: 18) }
                    }
                    .accessibilityHidden(true)
                }
                if !isOpen {
                    Banner(tone: .info, systemImage: "calendar",
                           text: Text("Your capsule opens on \(profile.calendar.opens(.q2).formatted(.dateTime.day().month(.wide))). Here's a preview."))
                }
                if let outfit = next {
                    outfitCard(outfit)
                } else if outfits.isEmpty {
                    Card {
                        Text("Add a few more pieces").font(.headline)
                        Text("Outfits need shoes plus a top and bottom, or a dress.").font(.subheadline).foregroundStyle(VelvetColor.muted)
                    }
                } else {
                    Card {
                        Text("All done: \(keptCount) outfits kept").font(.headline)
                        Text("You'll see one each day on Today.").font(.subheadline).foregroundStyle(VelvetColor.muted)
                    }
                }
                HStack(spacing: 10) {
                    ProgressBar(value: Double(keptCount) / Double(max(1, min(CapsuleBuilder.target, outfits.count))))
                    Text("\(keptCount) kept").font(.subheadline.weight(.semibold))
                }
                let gaps = CapsuleBuilder.gaps(in: items.map(\.piece))
                if !gaps.isEmpty {
                    Card {
                        Text("Missing for your era").font(.headline)
                        FlowChips(items: gaps)
                    }
                }
            }
            .padding(20)
            .readableColumn()
        }
        .background(VelvetColor.bg)
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
    }

    private func outfitCard(_ outfit: Outfit) -> some View {
        Card {
            Text("Outfit \(decided.count + 1) of \(outfits.count)").font(.caption).foregroundStyle(VelvetColor.muted)
            HStack(spacing: 8) {
                ForEach(outfit.pieceIDs, id: \.self) { id in
                    PiecePhoto(item: items.first { $0.id.uuidString == id }).frame(height: 120)
                }
            }
            Text(outfit.name).font(.headline).foregroundStyle(VelvetColor.ink)
            HStack(spacing: 10) {
                Button("Skip") { choose(outfit, keep: false) }.buttonStyle(.ghost)
                Button("Keep ♥") { choose(outfit, keep: true) }.buttonStyle(.primary)
            }
        }
    }

    private func choose(_ outfit: Outfit, keep: Bool) {
        let finishing = decided.count + 1 >= outfits.count && (keep || keptCount > 0)
        context.insert(OutfitChoice(outfitID: outfit.id, kept: keep))
        try? context.save()
        if keep { AppAnalytics.shared.log(.outfitKept) }
        if finishing { Pro.happyMoment("capsuleDone") }
    }
}
