import Foundation

/// An era: the identity she picks for the year (build doc › Content plan: 6 + "name your own").
public struct Era: Identifiable, Sendable, Hashable {
    public let id: String
    public let name: String
    public let line: String
    /// Capsule palette, hex, light to dark.
    public let palette: [String]
    public let symbol: String

    public static let custom = "custom"

    public static let all: [Era] = [
        Era(id: "soft_life", name: "Soft life, high standards", line: "Calm mornings, clear limits, nothing rushed.",
            palette: ["#EFE4D3", "#F0C9C6", "#8A6A55", "#2F2A2A"], symbol: "leaf"),
        Era(id: "rich_disciplined", name: "Rich & disciplined", line: "Money habits, early nights, quiet confidence.",
            palette: ["#F4EFE6", "#C9B79C", "#2E3A4F", "#111111"], symbol: "chart.line.uptrend.xyaxis"),
        Era(id: "career_it_girl", name: "Career it girl", line: "Big goals, a polished look, a full calendar.",
            palette: ["#FFFFFF", "#D9D4CF", "#6B5B4E", "#1C1C1C"], symbol: "briefcase"),
        Era(id: "tuscan_summer", name: "Tuscan summer girl", line: "Sun, linen, long walks and good food.",
            palette: ["#FBF4E6", "#E7C59A", "#B5651D", "#6E7F4F"], symbol: "sun.max"),
        Era(id: "baddie", name: "Baddie era", line: "Bold glam, gym mornings, zero apologies.",
            palette: ["#F2E6E9", "#B3123C", "#3A1F2B", "#0D0D0D"], symbol: "flame"),
        Era(id: "wellness_girl", name: "Wellness girl", line: "Pilates, green juice, eight hours of sleep.",
            palette: ["#F6F3EC", "#CFE0C3", "#8DA47E", "#3F4A3C"], symbol: "figure.mind.and.body"),
    ]

    public static func named(_ id: String, custom: String? = nil) -> Era {
        if id == Era.custom {
            return Era(id: Era.custom, name: (custom?.isEmpty == false ? custom! : "My era"),
                       line: "Your own rules for the year.", palette: Era.all[0].palette, symbol: "star")
        }
        return all.first { $0.id == id } ?? all[0]
    }
}
