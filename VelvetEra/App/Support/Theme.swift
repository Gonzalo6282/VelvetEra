import SliceUI
import SwiftUI
import UIKit

/// Velvet Era colours (approved mockup, 10 Dec 2026): warm cream, blush and deep rose.
enum VelvetColor {
    static let bg = Color(hex: "#F6EFE7")
    static let card = Color.white
    static let blush = Color(hex: "#F3DCDD")
    static let rose = Color(hex: "#E8B4B8")
    static let accent = Color(hex: "#8E4F57")
    static let ink = Color(hex: "#3B2A2A")
    static let muted = Color(hex: "#6E5A57")
    static let sand = Color(hex: "#EADBC8")
    static let line = Color(hex: "#E5D8CC")
}

extension SliceTheme {
    /// Always light: the cream look is the brand.
    static let velvet = SliceTheme(
        appearance: .light,
        accent: VelvetColor.accent,
        accentSoft: VelvetColor.blush,
        accentEdge: VelvetColor.rose,
        onAccent: .white,
        canvas: VelvetColor.bg,
        surface: VelvetColor.card,
        surfaceAlt: VelvetColor.blush.opacity(0.6),
        line: VelvetColor.line,
        ink: VelvetColor.ink,
        inkSecondary: VelvetColor.muted,
        inkTertiary: VelvetColor.muted.opacity(0.7),
        success: VelvetColor.accent,
        successInk: .white,
        danger: Color(hex: "#B3261E"),
        warning: Color(hex: "#B26A00"),
        chipBackground: VelvetColor.blush,
        chipInk: VelvetColor.accent,
        text: .system,
        display: .system(design: .serif)
    )
}

extension Font {
    /// Serif titles (the mockup's Lora, drawn with the system serif).
    static func velvetTitle(_ size: CGFloat = 30) -> Font { .system(size: size, weight: .semibold, design: .serif) }
    static func velvetItalic(_ size: CGFloat = 15) -> Font { .system(size: size, weight: .regular, design: .serif).italic() }
}

/// White rounded card used across screens.
struct Card<Content: View>: View {
    var padding: CGFloat = 16
    var fill: Color = VelvetColor.card
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) { content }
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(fill, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

struct ProgressBar: View {
    var value: Double

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(VelvetColor.blush)
                Capsule().fill(VelvetColor.accent).frame(width: max(0, min(1, value)) * geo.size.width)
            }
        }
        .frame(height: 8)
        .accessibilityElement()
        .accessibilityValue(Text("\(Int(value * 100)) percent"))
    }
}

struct Chip: View {
    var text: String
    var filled = false

    var body: some View {
        Text(text)
            .font(.caption)
            .padding(.horizontal, 10).padding(.vertical, 5)
            .background(filled ? VelvetColor.blush : VelvetColor.bg, in: Capsule())
            .foregroundStyle(VelvetColor.ink)
    }
}

extension View {
    /// Keeps a screen's content at a comfortable reading width on iPad (and in wide windows),
    /// centred on the cream background. No effect on iPhone.
    func readableColumn(_ width: CGFloat = 680) -> some View {
        frame(maxWidth: width, alignment: .leading).frame(maxWidth: .infinity)
    }
}

/// A photo that fills its box and is cropped to it, without pushing the layout wider than the box.
struct FillPhoto: View {
    let image: UIImage

    var body: some View {
        Color.clear
            .overlay { Image(uiImage: image).resizable().scaledToFill() }
            .clipped()
    }
}
