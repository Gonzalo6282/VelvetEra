import Foundation
import Testing
@testable import VelvetKit

private let utc: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "UTC")!
    return c
}()

private func date(_ y: Int, _ m: Int, _ d: Int) -> Date {
    utc.date(from: DateComponents(year: y, month: m, day: d))!
}

@Suite struct ProfileTests {
    @Test func focusAreasAreTheThreeLowest() {
        let inputs = PlanInputs(scores: [.appearance: 8, .health: 3, .career: 6, .finances: 2, .relationships: 9, .mindset: 3, .lifestyle: 7])
        #expect(inputs.focusAreas == [.finances, .health, .mindset])
    }

    @Test func tiesKeepAuditOrder() {
        #expect(PlanInputs().focusAreas == [.appearance, .health, .career])
    }
}

@Suite struct CalendarTests {
    @Test func decemberStartPlansNextYear() {
        let cal = PlanCalendar(startedOn: date(2026, 12, 10), calendar: utc)
        #expect(cal.year == 2027)
        #expect(cal.isOpen(.q1, on: date(2026, 12, 10)))
        #expect(!cal.isOpen(.q2, on: date(2027, 3, 31)))
        #expect(cal.isOpen(.q2, on: date(2027, 4, 1)))
        #expect(cal.current(on: date(2027, 7, 2)) == .q3)
        #expect(cal.week(on: date(2026, 12, 20)) == 1)
        #expect(cal.week(on: date(2027, 1, 15)) == 3)
        #expect(cal.week(on: date(2027, 3, 31)) == 13)
    }

    @Test func midYearStartUsesThisYear() {
        let cal = PlanCalendar(startedOn: date(2027, 5, 3), calendar: utc)
        #expect(cal.year == 2027)
        #expect(cal.current(on: date(2027, 5, 3)) == .q2)
    }
}

@Suite struct DailyPlanTests {
    let inputs = PlanInputs(scores: [.finances: 2, .health: 3, .mindset: 4], time: .fifteen)

    @Test func countMatchesTimeAndSkincareFramesTheDay() {
        let list = DailyPlan.tasks(for: inputs, quarter: .q1, dayIndex: 10)
        #expect(list.count == 7)
        #expect(list.first?.id == TaskLibrary.skincareAM)
        #expect(list.last?.id == TaskLibrary.skincarePM)
        #expect(Set(list.map(\.id)).count == list.count)
    }

    @Test func focusAreasComeFirstAndQuarterTaskLeads() {
        let list = DailyPlan.tasks(for: inputs, quarter: .q1, dayIndex: 3)
        #expect(list[1].id == "closet_reset")
        let areas = list.dropFirst(2).prefix(3).compactMap { TaskLibrary.card($0.id)?.area }
        #expect(areas == [.finances, .health, .mindset])
    }

    @Test func rotatesDayToDay() {
        let a = DailyPlan.tasks(for: inputs, quarter: .q1, dayIndex: 1).map(\.id)
        let b = DailyPlan.tasks(for: inputs, quarter: .q1, dayIndex: 2).map(\.id)
        #expect(a != b)
    }

    @Test func everyTimeOptionFills() {
        for t in DailyTime.allCases {
            var i = inputs
            i.time = t
            for q in Quarter.allCases {
                #expect(DailyPlan.tasks(for: i, quarter: q, dayIndex: 99).count == t.taskCount)
            }
        }
    }

    @Test func noWeightOrBrandWords() {
        let banned = ["weight", " kg", "lbs", "calorie", "diet"]
        for card in TaskLibrary.pool {
            for word in banned { #expect(!card.title.lowercased().contains(word), "\(card.id)") }
        }
    }
}

@Suite struct StreakTests {
    @Test func countsBackFromToday() {
        let days: Set<String> = ["2027-01-03", "2027-01-04", "2027-01-05"]
        #expect(Streak.current(doneDays: days, today: date(2027, 1, 5), calendar: utc) == 3)
    }

    @Test func todayNotDoneYetKeepsYesterdaysStreak() {
        let days: Set<String> = ["2027-01-03", "2027-01-04"]
        #expect(Streak.current(doneDays: days, today: date(2027, 1, 5), calendar: utc) == 2)
        #expect(Streak.current(doneDays: days, today: date(2027, 1, 7), calendar: utc) == 0)
    }
}

@Suite struct CapsuleTests {
    let pieces = [
        ClosetPiece(id: "t1", name: "Cream knit", category: .top),
        ClosetPiece(id: "t2", name: "White tee", category: .top),
        ClosetPiece(id: "b1", name: "Wide jeans", category: .bottom),
        ClosetPiece(id: "b2", name: "Midi skirt", category: .bottom),
        ClosetPiece(id: "d1", name: "Slip dress", category: .dress),
        ClosetPiece(id: "s1", name: "Loafers", category: .shoes),
        ClosetPiece(id: "s2", name: "Ballet flats", category: .shoes),
        ClosetPiece(id: "o1", name: "Mocha coat", category: .outerwear),
    ]

    @Test func buildsRuleBasedOutfits() {
        let outfits = CapsuleBuilder.outfits(from: pieces)
        #expect(outfits.count == 10)  // (2 tops × 2 bottoms + 1 dress) × 2 shoes
        #expect(outfits.allSatisfy { $0.pieceIDs.contains { $0.hasPrefix("s") } })
        #expect(Set(outfits.map(\.id)).count == outfits.count)
        #expect(outfits.contains { $0.pieceIDs.contains("o1") })
    }

    @Test func noShoesNoOutfits() {
        #expect(CapsuleBuilder.outfits(from: pieces.filter { $0.category != .shoes }).isEmpty)
        #expect(CapsuleBuilder.gaps(in: []).contains("A pair of everyday shoes"))
    }

    @Test func respectsLimit() {
        #expect(CapsuleBuilder.outfits(from: pieces, limit: 4).count == 4)
    }
}

@Suite struct WidgetSnapshotTests {
    private func snapshot(pro: Bool) -> WidgetSnapshot {
        WidgetSnapshot(name: "Maya", eraID: "soft_life", customEra: "", boardLine: "Line", inputs: PlanInputs(),
                       startedAt: date(2027, 1, 1), isPro: pro, done: [:],
                       custom: ["2027-01-05": [.init(id: "custom-1", title: "Call mum")]])
    }

    @Test func freeShowsThreeTasksAndCountsTheRest() {
        let day = snapshot(pro: false).day(on: date(2027, 1, 5), calendar: utc)
        #expect(day.tasks.count == DailyPlan.freeTaskCount)
        #expect(day.lockedCount == DailyTime.fifteen.taskCount - DailyPlan.freeTaskCount)
    }

    @Test func proShowsFullListAndOwnTasks() {
        let day = snapshot(pro: true).day(on: date(2027, 1, 5), calendar: utc)
        #expect(day.tasks.count == DailyTime.fifteen.taskCount + 1)
        #expect(day.tasks.last?.task.title == "Call mum")
        #expect(day.lockedCount == 0)
    }

    @Test func toggleTicksUnticksAndRemembersForTheApp() {
        var s = snapshot(pro: true)
        let first = s.day(on: date(2027, 1, 5), calendar: utc).tasks[0].id
        s.toggle(taskID: first, dayKey: "2027-01-05")
        #expect(s.day(on: date(2027, 1, 5), calendar: utc).doneCount == 1)
        #expect(s.day(on: date(2027, 1, 5), calendar: utc).streak == 1)
        s.toggle(taskID: first, dayKey: "2027-01-05")
        #expect(s.day(on: date(2027, 1, 5), calendar: utc).doneCount == 0)
        #expect(s.pending == [.init(dayKey: "2027-01-05", taskID: first, done: false)])
    }

    @Test func roundTripsAsJSON() throws {
        let s = snapshot(pro: true)
        let back = try JSONDecoder().decode(WidgetSnapshot.self, from: JSONEncoder().encode(s))
        #expect(back == s)
    }
}
