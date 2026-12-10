import Foundation

/// The closet is 12 favourite pieces, not a whole wardrobe (closet design, 10 Dec 2026).
public enum ClosetCategory: String, CaseIterable, Codable, Sendable, Identifiable {
    case top, bottom, dress, outerwear, shoes, accessory
    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .top: "Top"
        case .bottom: "Bottom"
        case .dress: "Dress"
        case .outerwear: "Coat or jacket"
        case .shoes: "Shoes"
        case .accessory: "Accessory"
        }
    }
}

public struct ClosetPiece: Identifiable, Sendable, Hashable {
    public let id: String
    public let name: String
    public let category: ClosetCategory

    public init(id: String, name: String, category: ClosetCategory) {
        self.id = id
        self.name = name
        self.category = category
    }
}

/// An outfit made by rules, not generative AI: top + bottom + shoes, or dress + shoes,
/// plus outerwear on every other outfit when she has some.
public struct Outfit: Identifiable, Sendable, Hashable {
    public let pieceIDs: [String]
    public let name: String
    public var id: String { pieceIDs.joined(separator: "+") }
}

public enum CapsuleBuilder {
    public static let maxPieces = 12
    public static let target = 30

    public static func outfits(from pieces: [ClosetPiece], limit: Int = target) -> [Outfit] {
        let tops = pieces.filter { $0.category == .top }
        let bottoms = pieces.filter { $0.category == .bottom }
        let dresses = pieces.filter { $0.category == .dress }
        let shoes = pieces.filter { $0.category == .shoes }
        let outer = pieces.filter { $0.category == .outerwear }
        guard !shoes.isEmpty else { return [] }

        var bases: [[ClosetPiece]] = []
        for t in tops { for b in bottoms { bases.append([t, b]) } }
        for d in dresses { bases.append([d]) }

        var result: [Outfit] = []
        var i = 0
        for base in bases {
            for s in shoes {
                var set = base + [s]
                if !outer.isEmpty, i % 2 == 1 { set.append(outer[(i / 2) % outer.count]) }
                result.append(Outfit(pieceIDs: set.map(\.id), name: set.map(\.name).joined(separator: " + ")))
                i += 1
                if result.count >= limit { return result }
            }
        }
        return result
    }

    /// What's missing for a working capsule, in plain words.
    public static func gaps(in pieces: [ClosetPiece]) -> [String] {
        var out: [String] = []
        let count = { (c: ClosetCategory) in pieces.filter { $0.category == c }.count }
        if count(.shoes) == 0 { out.append("A pair of everyday shoes") }
        if count(.top) < 3 && count(.dress) == 0 { out.append("\(3 - count(.top)) more top\(3 - count(.top) == 1 ? "" : "s")") }
        if count(.bottom) < 2 && count(.dress) == 0 { out.append("\(2 - count(.bottom)) more bottom\(2 - count(.bottom) == 1 ? "" : "s")") }
        if count(.outerwear) == 0 { out.append("A coat or jacket") }
        return out
    }
}
