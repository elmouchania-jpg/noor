import Foundation
import SwiftUI

// MARK: - Formatting

enum NoorFormat {
    static let locale = Locale(identifier: "nl_NL")

    private static let dayKeyFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    private static let longDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.dateFormat = "EEEE d MMMM"
        return formatter
    }()

    private static let shortDayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.dateFormat = "EEE"
        return formatter
    }()

    private static let monthFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.dateFormat = "MMMM yyyy"
        return formatter
    }()

    private static let shortDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.dateFormat = "d MMM"
        return formatter
    }()

    private static let currencyFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.locale = locale
        formatter.numberStyle = .currency
        formatter.currencyCode = "EUR"
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 2
        return formatter
    }()

    static func dayKey(_ date: Date) -> String {
        dayKeyFormatter.string(from: date)
    }

    static func time(_ date: Date) -> String {
        timeFormatter.string(from: date)
    }

    static func longDate(_ date: Date) -> String {
        longDateFormatter.string(from: date).capitalizedFirst
    }

    static func shortDay(_ date: Date) -> String {
        shortDayFormatter.string(from: date).capitalizedFirst
    }

    static func shortDate(_ date: Date) -> String {
        shortDateFormatter.string(from: date)
    }

    static func monthTitle(_ date: Date) -> String {
        monthFormatter.string(from: date).capitalizedFirst
    }

    static func currency(_ value: Double) -> String {
        currencyFormatter.string(from: NSNumber(value: value)) ?? "€ \(value)"
    }

    static func number(_ value: Int) -> String {
        let formatter = NumberFormatter()
        formatter.locale = locale
        formatter.numberStyle = .decimal
        return formatter.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    static func minutes(_ total: Int) -> String {
        if total < 60 { return "\(total) min" }
        let hours = total / 60
        let rest = total % 60
        if rest == 0 { return "\(hours) u" }
        return "\(hours) u \(rest) min"
    }

    static func greeting(for date: Date = Date()) -> String {
        let hour = Calendar.current.component(.hour, from: date)
        switch hour {
        case 0..<6: return "Goedenacht"
        case 6..<12: return "Goedemorgen"
        case 12..<18: return "Goedemiddag"
        default: return "Goedenavond"
        }
    }

    static func countdown(from now: Date, to date: Date) -> String {
        let total = max(0, Int(date.timeIntervalSince(now)))
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        if hours > 0 {
            return "over \(hours) u \(minutes) min"
        }
        if minutes > 0 {
            return "over \(minutes) min"
        }
        return "nu"
    }
}

extension String {
    var capitalizedFirst: String {
        guard let first = first else { return self }
        return String(first).uppercased() + dropFirst()
    }
}

extension Date {
    var startOfDay: Date {
        Calendar.current.startOfDay(for: self)
    }

    var endOfDay: Date {
        Calendar.current.date(bySettingHour: 23, minute: 59, second: 59, of: self) ?? self
    }

    var dayKey: String {
        NoorFormat.dayKey(self)
    }

    func addingDays(_ days: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: days, to: self) ?? self
    }
}

// MARK: - Planning

enum TaskCategory: String, CaseIterable, Codable, Identifiable {
    case school, work, sport, prayer, personal, health, other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .school: return "School"
        case .work: return "Werk"
        case .sport: return "Sport"
        case .prayer: return "Gebed"
        case .personal: return "Persoonlijk"
        case .health: return "Gezondheid"
        case .other: return "Overig"
        }
    }

    var icon: String {
        switch self {
        case .school: return "book.closed.fill"
        case .work: return "briefcase.fill"
        case .sport: return "figure.run"
        case .prayer: return "sparkles"
        case .personal: return "person.fill"
        case .health: return "heart.fill"
        case .other: return "square.grid.2x2.fill"
        }
    }

    var tint: Color {
        switch self {
        case .school: return NoorTheme.sky
        case .work: return NoorTheme.lavender
        case .sport: return NoorTheme.emerald
        case .prayer: return NoorTheme.gold
        case .personal: return NoorTheme.coral
        case .health: return NoorTheme.teal
        case .other: return NoorTheme.inkSoft
        }
    }
}

struct PlanTask: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var note: String = ""
    var day: Date
    var startMinutes: Int
    var durationMinutes: Int
    var category: TaskCategory
    var isDone: Bool = false

    var startDate: Date {
        let calendar = Calendar.current
        let base = calendar.startOfDay(for: day)
        return calendar.date(byAdding: .minute, value: startMinutes, to: base) ?? base
    }

    var endDate: Date {
        startDate.addingTimeInterval(TimeInterval(durationMinutes * 60))
    }

    var timeRange: String {
        "\(NoorFormat.time(startDate)) – \(NoorFormat.time(endDate))"
    }
}

// MARK: - Nutrition

enum Meal: String, CaseIterable, Codable, Identifiable {
    case breakfast, lunch, dinner, snack

    var id: String { rawValue }

    var title: String {
        switch self {
        case .breakfast: return "Ontbijt"
        case .lunch: return "Lunch"
        case .dinner: return "Diner"
        case .snack: return "Snack"
        }
    }

    var icon: String {
        switch self {
        case .breakfast: return "sunrise.fill"
        case .lunch: return "sun.max.fill"
        case .dinner: return "moon.stars.fill"
        case .snack: return "leaf.fill"
        }
    }

    var tint: Color {
        switch self {
        case .breakfast: return NoorTheme.gold
        case .lunch: return NoorTheme.emerald
        case .dinner: return NoorTheme.lavender
        case .snack: return NoorTheme.coral
        }
    }
}

struct FoodEntry: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var calories: Int
    var protein: Double = 0
    var meal: Meal
    var date: Date = Date()
}

// MARK: - Money

enum MoneyKind: String, CaseIterable, Codable, Identifiable {
    case expense, income

    var id: String { rawValue }

    var title: String {
        switch self {
        case .expense: return "Uitgave"
        case .income: return "Inkomst"
        }
    }
}

enum MoneyCategory: String, CaseIterable, Codable, Identifiable {
    case groceries, eatingOut, transport, bills, health, fun, shopping, family, sadaqah
    case salary, extraIncome, gift, other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .groceries: return "Boodschappen"
        case .eatingOut: return "Eten buiten"
        case .transport: return "Vervoer"
        case .bills: return "Rekeningen"
        case .health: return "Gezondheid"
        case .fun: return "Vrije tijd"
        case .shopping: return "Shoppen"
        case .family: return "Familie"
        case .sadaqah: return "Sadaqah"
        case .salary: return "Salaris"
        case .extraIncome: return "Extra inkomen"
        case .gift: return "Cadeau"
        case .other: return "Overig"
        }
    }

    var icon: String {
        switch self {
        case .groceries: return "cart.fill"
        case .eatingOut: return "fork.knife"
        case .transport: return "car.fill"
        case .bills: return "bolt.fill"
        case .health: return "cross.case.fill"
        case .fun: return "gamecontroller.fill"
        case .shopping: return "bag.fill"
        case .family: return "heart.fill"
        case .sadaqah: return "hands.sparkles.fill"
        case .salary: return "banknote.fill"
        case .extraIncome: return "plus.circle.fill"
        case .gift: return "gift.fill"
        case .other: return "ellipsis.circle.fill"
        }
    }

    var tint: Color {
        switch self {
        case .groceries: return NoorTheme.emerald
        case .eatingOut: return NoorTheme.coral
        case .transport: return NoorTheme.sky
        case .bills: return NoorTheme.gold
        case .health: return NoorTheme.teal
        case .fun: return NoorTheme.lavender
        case .shopping: return NoorTheme.rose
        case .family: return NoorTheme.coral
        case .sadaqah: return NoorTheme.emerald
        case .salary: return NoorTheme.emerald
        case .extraIncome: return NoorTheme.sky
        case .gift: return NoorTheme.gold
        case .other: return NoorTheme.inkSoft
        }
    }

    static func options(for kind: MoneyKind) -> [MoneyCategory] {
        switch kind {
        case .expense:
            return [.groceries, .eatingOut, .transport, .bills, .health, .fun, .shopping, .family, .sadaqah, .other]
        case .income:
            return [.salary, .extraIncome, .gift, .other]
        }
    }
}

struct MoneyEntry: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var amount: Double
    var kind: MoneyKind
    var category: MoneyCategory
    var date: Date = Date()
    var note: String = ""

    var signedAmount: Double {
        kind == .income ? amount : -amount
    }
}

// MARK: - Focus, gym, Quran, settings

struct FocusSession: Identifiable, Codable, Equatable {
    var id = UUID()
    var startedAt: Date
    var minutes: Int
    var label: String
    var completed: Bool = true
}

struct GymState: Codable, Equatable {
    var completedDays: Set<String> = []
    var skippedDays: Set<String> = []
    var socialBlockUntil: Date?

    enum Status {
        case none, done, skipped
    }

    func status(on date: Date) -> Status {
        let key = NoorFormat.dayKey(date)
        if completedDays.contains(key) { return .done }
        if skippedDays.contains(key) { return .skipped }
        return .none
    }

    func isBlockActive(at now: Date = Date()) -> Bool {
        guard let until = socialBlockUntil else { return false }
        return until > now
    }
}

struct QuranState: Codable, Equatable {
    var lastSurah: Int = 1
    var lastAyah: Int = 1
    var versesReadToday: Int = 0
    var lastReadDay: String = ""
    var readAyahs: [String: Set<Int>] = [:]

    func isRead(surah: Int, ayah: Int) -> Bool {
        readAyahs[String(surah)]?.contains(ayah) ?? false
    }
}

struct UserSettings: Codable, Equatable {
    var name: String = "Vriend"
    var calorieGoal: Int = 2000
    var proteinGoal: Double = 120
    var stepGoal: Int = 10000
    var monthlyBudget: Double = 600
    var quranDailyGoal: Int = 10
    var focusMinutes: Int = 25
    var prayerMethod: Int = 3

    static let prayerMethods: [(id: Int, name: String)] = [
        (3, "Muslim World League"),
        (2, "ISNA (Noord-Amerika)"),
        (4, "Umm al-Qura (Mekka)"),
        (5, "Egypte"),
        (1, "Karachi"),
        (13, "Diyanet (Turkije)"),
        (15, "Moonsighting Committee")
    ]
}

// MARK: - Persisted snapshot

struct PersistedState: Codable {
    var tasks: [PlanTask] = []
    var foods: [FoodEntry] = []
    var money: [MoneyEntry] = []
    var focusSessions: [FocusSession] = []
    var gym: GymState = GymState()
    var quran: QuranState = QuranState()
    var settings: UserSettings = UserSettings()
}
