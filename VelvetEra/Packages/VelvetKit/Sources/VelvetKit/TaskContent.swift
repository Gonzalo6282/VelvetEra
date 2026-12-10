import Foundation

/// One task card. Written in our own words: general habits, no brands, no medical claims, no weight targets.
public struct TaskCard: Identifiable, Sendable, Hashable {
    public let id: String
    public let title: String
    public let tag: String
    public let area: LifeArea
    /// Empty = every quarter.
    public let quarters: Set<Quarter>

    public init(_ id: String, _ title: String, _ tag: String, _ area: LifeArea, _ quarters: Set<Quarter> = []) {
        self.id = id
        self.title = title
        self.tag = tag
        self.area = area
        self.quarters = quarters
    }

    public func fits(_ q: Quarter) -> Bool { quarters.isEmpty || quarters.contains(q) }
}

/// Skincare steps by skin type and routine level (general steps only, build doc › Content plan).
public enum SkincareRoutine {
    public static func morning(_ skin: SkinType, _ level: RoutineLevel) -> String {
        let cleanse = skin == .dry ? "Rinse with water or a gentle cleanser" : "Gentle cleanser"
        let moisture = skin == .oily ? "light gel moisturiser" : "moisturiser"
        switch level {
        case .none: return "\(cleanse), \(moisture), SPF 30+"
        case .basic: return "\(cleanse), \(moisture), SPF 30+"
        case .full: return "\(cleanse), serum, eye cream, \(moisture), SPF 30+"
        }
    }

    public static func evening(_ skin: SkinType, _ level: RoutineLevel) -> String {
        let remove = skin == .oily || skin == .combination ? "Double cleanse" : "Remove make-up, gentle cleanse"
        let moisture = skin == .dry ? "richer night cream" : "moisturiser"
        switch level {
        case .none: return "Cleanse and \(moisture)"
        case .basic: return "\(remove), \(moisture)"
        case .full: return "\(remove), treatment (go slowly with actives), \(moisture), lip balm"
        }
    }
}

public enum TaskLibrary {
    public static let skincareAM = "skin_am"
    public static let skincarePM = "skin_pm"

    /// Rotating tasks. Q1 is complete for launch; Q2-Q4 add their own on top.
    public static let pool: [TaskCard] = [
        // Appearance: make-up, hair, nails, teeth, style
        TaskCard("brows", "Brush brows up, set with clear gel", "Make-up", .appearance),
        TaskCard("lip_balm", "Lip balm morning and night", "Make-up", .appearance),
        TaskCard("no_makeup", "Try the 5-minute no-make-up make-up look", "Make-up", .appearance),
        TaskCard("clean_brushes", "Wash your make-up brushes", "Make-up", .appearance),
        TaskCard("hair_oil", "Oil the ends of your hair", "Hair", .appearance),
        TaskCard("silk", "Sleep on a silk pillowcase or tie hair loosely", "Hair", .appearance),
        TaskCard("hair_mask", "Hair mask while you shower", "Hair", .appearance),
        TaskCard("nails", "File and shape your nails", "Nails", .appearance),
        TaskCard("cuticles", "Cuticle oil before bed", "Nails", .appearance),
        TaskCard("floss", "Floss tonight", "Teeth", .appearance),
        TaskCard("tongue", "Brush your tongue too", "Teeth", .appearance),
        TaskCard("body_lotion", "Body lotion straight after your shower", "Body care", .appearance),
        TaskCard("exfoliate", "Gentle body exfoliation", "Body care", .appearance),
        TaskCard("perfume", "Pick a signature scent for the week", "Style", .appearance),
        TaskCard("outfit_eve", "Lay out tomorrow's outfit tonight", "Style", .appearance),
        TaskCard("steam", "Steam or iron one favourite piece", "Style", .appearance),
        TaskCard("posture", "Three posture checks today: shoulders down, chin level", "Presence", .appearance),
        TaskCard("closet_reset", "Closet reset: keep your 12 favourite pieces", "Style · Q1", .appearance, [.q1]),
        TaskCard("wear_capsule", "Wear today's outfit, snap a mirror pic", "Style · Q2 capsule", .appearance, [.q2, .q3, .q4]),
        TaskCard("signature_look", "Practise your signature make-up look", "Make-up · Q2", .appearance, [.q2]),
        // Health & fitness
        TaskCard("walk20", "20 minute walk", "Body", .health),
        TaskCard("walk_phone_free", "Walk without your phone for 15 minutes", "Body", .health),
        TaskCard("stretch10", "10 minutes of stretching", "Body", .health),
        TaskCard("pilates", "A short pilates or yoga video", "Body", .health),
        TaskCard("strength", "Strength workout, any length", "Body", .health),
        TaskCard("water", "Drink a glass of water first thing", "Morning", .health),
        TaskCard("daylight", "10 minutes of daylight before noon", "Morning", .health),
        TaskCard("veg", "Add a vegetable to every meal", "Food", .health),
        TaskCard("cook", "Cook one meal from scratch", "Food", .health),
        TaskCard("sleep_time", "Same bedtime as last night", "Sleep", .health),
        TaskCard("screens_off", "Screens off 30 minutes before bed", "Sleep", .health),
        TaskCard("dance", "Dance to three songs", "Body", .health),
        TaskCard("steps", "Take the stairs every time today", "Body", .health),
        // Career
        TaskCard("top3", "Write your top 3 tasks for tomorrow", "Career", .career),
        TaskCard("deep_work", "One 45-minute focus block, phone in another room", "Career", .career),
        TaskCard("inbox", "Clear your inbox to under 10", "Career", .career),
        TaskCard("learn20", "20 minutes learning a skill for work", "Career", .career),
        TaskCard("linkedin", "Update one line of your CV or profile", "Career", .career),
        TaskCard("reach_out", "Message one person you admire at work", "Career", .career),
        TaskCard("win_log", "Note one work win from this week", "Career", .career),
        TaskCard("career_goal", "Write your Q3 career goal in one sentence", "Career · Q3", .career, [.q3]),
        // Finances
        TaskCard("money_check", "5 minute money check", "Money", .finances),
        TaskCard("no_spend", "No-spend day", "Money", .finances),
        TaskCard("subs", "Cancel one subscription you don't use", "Money", .finances),
        TaskCard("save_auto", "Move a small amount into savings", "Money", .finances),
        TaskCard("wishlist_wait", "Put one purchase on a 48-hour wait list", "Money", .finances),
        TaskCard("budget_week", "Plan this week's food budget", "Money", .finances),
        TaskCard("net_worth", "Write down what you own and what you owe", "Money · Q3", .finances, [.q3]),
        // Relationships
        TaskCard("text_friend", "Text a friend just to check in", "Connection", .relationships),
        TaskCard("call_family", "Call someone in your family", "Connection", .relationships),
        TaskCard("plan_date", "Plan a friend date this month", "Connection", .relationships),
        TaskCard("compliment", "Give one genuine compliment", "Connection", .relationships),
        TaskCard("phone_dinner", "Phone away during one meal with someone", "Connection", .relationships),
        TaskCard("boundary", "Say no to one thing you don't want to do", "Boundaries", .relationships),
        // Mindset
        TaskCard("journal", "Journal for 5 minutes", "Mind", .mindset),
        TaskCard("gratitude", "Write 3 things you're grateful for", "Mind", .mindset),
        TaskCard("read10", "Read 10 pages", "Mind", .mindset),
        TaskCard("breathe", "Two minutes of slow breathing", "Mind", .mindset),
        TaskCard("affirm", "Read your era line out loud", "Mind", .mindset),
        TaskCard("unfollow", "Unfollow 5 accounts that make you feel worse", "Mind", .mindset),
        TaskCard("plan_tomorrow", "Plan 3 things for tomorrow", "Mind", .mindset),
        TaskCard("reflect_week", "What worked this week? Write two lines", "Mind", .mindset),
        TaskCard("review_year", "Look back: three things you're proud of this year", "Mind · Q4", .mindset, [.q4]),
        // Lifestyle and home
        TaskCard("make_bed", "Make your bed", "Home", .lifestyle),
        TaskCard("tidy10", "10 minute tidy", "Home", .lifestyle),
        TaskCard("fresh_sheets", "Fresh sheets", "Home", .lifestyle),
        TaskCard("flowers", "Buy yourself flowers or a plant", "Home", .lifestyle),
        TaskCard("sunday_reset", "Sunday reset: laundry, fridge, plan the week", "Home", .lifestyle),
        TaskCard("new_place", "Go somewhere new this week", "Life", .lifestyle),
        TaskCard("cafe_book", "Café and a book, alone", "Life", .lifestyle),
        TaskCard("playlist", "Make a playlist for your era", "Life", .lifestyle),
        TaskCard("hobby", "30 minutes on a hobby", "Life", .lifestyle),
        TaskCard("trip_plan", "Plan one trip or day out for this quarter", "Life · Q3", .lifestyle, [.q3]),
    ]

    public static func card(_ id: String) -> TaskCard? { pool.first { $0.id == id } }
}
