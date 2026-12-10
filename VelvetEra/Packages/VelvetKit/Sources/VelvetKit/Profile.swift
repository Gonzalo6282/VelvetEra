import Foundation

/// The seven areas of the life audit (build doc › Features).
public enum LifeArea: String, CaseIterable, Codable, Sendable, Identifiable {
    case appearance, health, career, finances, relationships, mindset, lifestyle

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .appearance: "Appearance"
        case .health: "Health & fitness"
        case .career: "Career"
        case .finances: "Finances"
        case .relationships: "Relationships"
        case .mindset: "Mindset"
        case .lifestyle: "Lifestyle"
        }
    }

    public var symbol: String {
        switch self {
        case .appearance: "sparkles"
        case .health: "figure.walk"
        case .career: "briefcase"
        case .finances: "creditcard"
        case .relationships: "heart"
        case .mindset: "brain.head.profile"
        case .lifestyle: "house"
        }
    }
}

public enum SkinType: String, CaseIterable, Codable, Sendable, Identifiable {
    case dry, oily, combination, normal
    public var id: String { rawValue }
    public var title: String { rawValue.capitalized }
}

/// How much of a routine she has today (onboarding step 6).
public enum RoutineLevel: String, CaseIterable, Codable, Sendable, Identifiable {
    case none, basic, full
    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .none: "I don't have one"
        case .basic: "Basic"
        case .full: "Full routine"
        }
    }
}

/// Minutes a day she can give (onboarding step 7). Sets how many tasks a day.
public enum DailyTime: Int, CaseIterable, Codable, Sendable, Identifiable {
    case five = 5, fifteen = 15, thirty = 30
    public var id: Int { rawValue }
    public var taskCount: Int {
        switch self {
        case .five: 5
        case .fifteen: 7
        case .thirty: 9
        }
    }
}

/// Everything the plan is built from. Stored by the app; logic here is pure.
public struct PlanInputs: Codable, Sendable, Equatable {
    public var scores: [LifeArea: Int]
    public var eraID: String
    public var skin: SkinType
    public var routine: RoutineLevel
    public var time: DailyTime

    public init(scores: [LifeArea: Int] = [:], eraID: String = Era.all[0].id, skin: SkinType = .normal,
                routine: RoutineLevel = .basic, time: DailyTime = .fifteen) {
        self.scores = scores
        self.eraID = eraID
        self.skin = skin
        self.routine = routine
        self.time = time
    }

    /// The 3 lowest-scored areas (ties keep the audit order), shown after the audit.
    public var focusAreas: [LifeArea] {
        LifeArea.allCases.enumerated()
            .sorted { (a, b) in
                let sa = scores[a.element] ?? 5, sb = scores[b.element] ?? 5
                return sa == sb ? a.offset < b.offset : sa < sb
            }
            .prefix(3).map(\.element)
    }
}
