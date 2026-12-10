import Foundation
import SwiftData
import VelvetKit

/// Her answers from onboarding. One per install.
@Model
final class Profile {
    var name: String = ""
    var ageRange: String = ""
    var scoresJSON: Data = Data()
    var eraID: String = Era.all[0].id
    var customEra: String = ""
    var skinRaw: String = SkinType.normal.rawValue
    var routineRaw: String = RoutineLevel.basic.rawValue
    var timeRaw: Int = DailyTime.fifteen.rawValue
    var reminderHour: Int = 8
    var reminderMinute: Int = 0
    var remindersOn: Bool = false
    var startedAt: Date = Date()
    var keepCount: Int = 0
    var donateCount: Int = 0
    var sellCount: Int = 0
    var boardLine: String = "She keeps the promises she makes to herself."

    init() {}

    var scores: [LifeArea: Int] {
        get {
            let raw = (try? JSONDecoder().decode([String: Int].self, from: scoresJSON)) ?? [:]
            return Dictionary(uniqueKeysWithValues: raw.compactMap { k, v in LifeArea(rawValue: k).map { ($0, v) } })
        }
        set {
            scoresJSON = (try? JSONEncoder().encode(Dictionary(uniqueKeysWithValues: newValue.map { ($0.key.rawValue, $0.value) }))) ?? Data()
        }
    }

    var era: Era { Era.named(eraID, custom: customEra) }
    var skin: SkinType { SkinType(rawValue: skinRaw) ?? .normal }
    var routine: RoutineLevel { RoutineLevel(rawValue: routineRaw) ?? .basic }
    var time: DailyTime { DailyTime(rawValue: timeRaw) ?? .fifteen }
    var calendar: PlanCalendar { PlanCalendar(startedOn: startedAt) }

    var inputs: PlanInputs {
        PlanInputs(scores: scores, eraID: eraID, skin: skin, routine: routine, time: time)
    }
}

/// A ticked task on a day.
@Model
final class DoneTask {
    var dayKey: String = ""
    var taskID: String = ""
    var doneAt: Date = Date()

    init(dayKey: String, taskID: String) {
        self.dayKey = dayKey
        self.taskID = taskID
    }
}

/// A task she added herself, for one day.
@Model
final class CustomTask {
    var id: UUID = UUID()
    var title: String = ""
    var dayKey: String = ""
    var createdAt: Date = Date()

    init(title: String, dayKey: String) {
        self.title = title
        self.dayKey = dayKey
    }
}

/// One of her 12 favourite pieces.
@Model
final class ClosetItem {
    var id: UUID = UUID()
    var name: String = ""
    var categoryRaw: String = ClosetCategory.top.rawValue
    @Attribute(.externalStorage) var photo: Data?
    var createdAt: Date = Date()

    init(name: String, category: ClosetCategory, photo: Data?) {
        self.name = name
        self.categoryRaw = category.rawValue
        self.photo = photo
    }

    var category: ClosetCategory { ClosetCategory(rawValue: categoryRaw) ?? .top }
    var piece: ClosetPiece { ClosetPiece(id: id.uuidString, name: name, category: category) }
}

/// Keep or skip on a capsule outfit.
@Model
final class OutfitChoice {
    var outfitID: String = ""
    var kept: Bool = false

    init(outfitID: String, kept: Bool) {
        self.outfitID = outfitID
        self.kept = kept
    }
}

/// The five vision board sections (build doc › Content plan).
enum BoardSection: String, CaseIterable, Identifiable {
    case style, wellness, career, social, home
    var id: String { rawValue }
    var title: String {
        switch self {
        case .style: "Style & beauty"
        case .wellness: "Body & wellness"
        case .career: "Career & income"
        case .social: "Relationships & social"
        case .home: "Home & lifestyle"
        }
    }
}

@Model
final class BoardPhoto {
    var sectionRaw: String = BoardSection.style.rawValue
    @Attribute(.externalStorage) var photo: Data?
    var createdAt: Date = Date()

    init(section: BoardSection, photo: Data?) {
        self.sectionRaw = section.rawValue
        self.photo = photo
    }
}

enum Store {
    static let models: [any PersistentModel.Type] = [Profile.self, DoneTask.self, CustomTask.self, ClosetItem.self,
                                                     OutfitChoice.self, BoardPhoto.self]
}
