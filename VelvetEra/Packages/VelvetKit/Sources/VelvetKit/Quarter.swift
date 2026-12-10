import Foundation

/// The four quarters of the plan year. Each opens on schedule (build doc › Paywall and pricing).
public enum Quarter: Int, CaseIterable, Sendable, Identifiable, Comparable {
    case q1 = 1, q2, q3, q4

    public var id: Int { rawValue }
    public static func < (a: Quarter, b: Quarter) -> Bool { a.rawValue < b.rawValue }

    public var title: String {
        switch self {
        case .q1: "Reset & routines"
        case .q2: "Appearance & lifestyle"
        case .q3: "Career, money & experiences"
        case .q4: "Refine & become her"
        }
    }

    public var summary: String {
        switch self {
        case .q1: "Build a morning, a skincare routine and a weekly money check that you actually keep."
        case .q2: "Your look, your style and your era capsule: 30 outfits from pieces you love."
        case .q3: "Work goals, a savings habit and the experiences you said you'd have."
        case .q4: "Keep what worked, drop what didn't, and look back at how far you came."
        }
    }

    public var label: String { "Q\(rawValue)" }
}

/// The plan's calendar: which year, when each quarter opens, which week we're in.
public struct PlanCalendar: Sendable {
    public let year: Int
    let calendar: Calendar

    /// A plan started in December is for the next year ("your 2027"); otherwise the current year.
    public init(startedOn start: Date, calendar: Calendar = .current) {
        self.calendar = calendar
        let c = calendar.dateComponents([.year, .month], from: start)
        self.year = (c.month ?? 1) == 12 ? (c.year ?? 2027) + 1 : (c.year ?? 2027)
    }

    public func opens(_ q: Quarter) -> Date {
        calendar.date(from: DateComponents(year: year, month: (q.rawValue - 1) * 3 + 1, day: 1)) ?? .distantFuture
    }

    /// Q1 is open from the day the plan starts (even in December); later quarters on their first day.
    public func isOpen(_ q: Quarter, on date: Date) -> Bool {
        q == .q1 || date >= opens(q)
    }

    public func current(on date: Date) -> Quarter {
        Quarter.allCases.last { isOpen($0, on: date) } ?? .q1
    }

    /// Week of the current quarter, 1...13 (December counts as Q1 week 1).
    public func week(on date: Date) -> Int {
        let q = current(on: date)
        let start = opens(q)
        guard date >= start else { return 1 }
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: start), to: calendar.startOfDay(for: date)).day ?? 0
        return min(13, days / 7 + 1)
    }
}
