import Foundation
import Combine

@MainActor
final class AppStore: ObservableObject {
    @Published var tasks: [PlanTask] { didSet { save() } }
    @Published var foods: [FoodEntry] { didSet { save() } }
    @Published var money: [MoneyEntry] { didSet { save() } }
    @Published var focusSessions: [FocusSession] { didSet { save() } }
    @Published var gym: GymState { didSet { save() } }
    @Published var quran: QuranState { didSet { save() } }
    @Published var settings: UserSettings { didSet { save() } }

    private static let storageKey = "noor.persisted.v1"

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.storageKey),
           let state = try? JSONDecoder().decode(PersistedState.self, from: data) {
            tasks = state.tasks
            foods = state.foods
            money = state.money
            focusSessions = state.focusSessions
            gym = state.gym
            quran = state.quran
            settings = state.settings
        } else {
            tasks = []
            foods = []
            money = []
            focusSessions = []
            gym = GymState()
            quran = QuranState()
            settings = UserSettings()
        }
    }

    private func save() {
        let state = PersistedState(
            tasks: tasks,
            foods: foods,
            money: money,
            focusSessions: focusSessions,
            gym: gym,
            quran: quran,
            settings: settings
        )
        if let data = try? JSONEncoder().encode(state) {
            UserDefaults.standard.set(data, forKey: Self.storageKey)
        }
    }

    // MARK: Planning

    func tasks(on date: Date) -> [PlanTask] {
        tasks
            .filter { Calendar.current.isDate($0.day, inSameDayAs: date) }
            .sorted { $0.startMinutes < $1.startMinutes }
    }

    func addTask(
        title: String,
        note: String,
        day: Date,
        startMinutes: Int,
        durationMinutes: Int,
        category: TaskCategory
    ) {
        let task = PlanTask(
            title: title,
            note: note,
            day: Calendar.current.startOfDay(for: day),
            startMinutes: startMinutes,
            durationMinutes: durationMinutes,
            category: category
        )
        tasks.append(task)
    }

    func toggleTask(id: UUID) {
        guard let index = tasks.firstIndex(where: { $0.id == id }) else { return }
        tasks[index].isDone.toggle()
    }

    func deleteTask(id: UUID) {
        tasks.removeAll { $0.id == id }
    }

    // MARK: Nutrition

    func foods(on date: Date) -> [FoodEntry] {
        foods
            .filter { Calendar.current.isDate($0.date, inSameDayAs: date) }
            .sorted { $0.date < $1.date }
    }

    func foods(on date: Date, meal: Meal) -> [FoodEntry] {
        foods(on: date).filter { $0.meal == meal }
    }

    func calories(on date: Date) -> Int {
        foods(on: date).reduce(0) { $0 + $1.calories }
    }

    func protein(on date: Date) -> Double {
        foods(on: date).reduce(0) { $0 + $1.protein }
    }

    func addFood(name: String, calories: Int, protein: Double, meal: Meal, date: Date) {
        foods.append(FoodEntry(name: name, calories: calories, protein: protein, meal: meal, date: date))
    }

    func deleteFood(id: UUID) {
        foods.removeAll { $0.id == id }
    }

    // MARK: Money

    func money(inMonthOf date: Date) -> [MoneyEntry] {
        let calendar = Calendar.current
        return money
            .filter { calendar.isDate($0.date, equalTo: date, toGranularity: .month) }
            .sorted { $0.date > $1.date }
    }

    func income(inMonthOf date: Date) -> Double {
        money(inMonthOf: date).filter { $0.kind == .income }.reduce(0) { $0 + $1.amount }
    }

    func expenses(inMonthOf date: Date) -> Double {
        money(inMonthOf: date).filter { $0.kind == .expense }.reduce(0) { $0 + $1.amount }
    }

    func balance(inMonthOf date: Date) -> Double {
        income(inMonthOf: date) - expenses(inMonthOf: date)
    }

    func expensesByCategory(inMonthOf date: Date) -> [(category: MoneyCategory, total: Double)] {
        let entries = money(inMonthOf: date).filter { $0.kind == .expense }
        return MoneyCategory.allCases
            .map { category in
                (category: category, total: entries.filter { $0.category == category }.reduce(0) { $0 + $1.amount })
            }
            .filter { $0.total > 0 }
            .sorted { $0.total > $1.total }
    }

    func addMoney(title: String, amount: Double, kind: MoneyKind, category: MoneyCategory, date: Date, note: String) {
        money.append(
            MoneyEntry(title: title, amount: amount, kind: kind, category: category, date: date, note: note)
        )
    }

    func deleteMoney(id: UUID) {
        money.removeAll { $0.id == id }
    }

    // MARK: Gym

    func markGymDone(on date: Date = Date()) {
        let key = NoorFormat.dayKey(date)
        gym.completedDays.insert(key)
        gym.skippedDays.remove(key)
        if Calendar.current.isDateInToday(date) {
            gym.socialBlockUntil = nil
        }
    }

    func markGymSkipped(on date: Date = Date()) {
        let key = NoorFormat.dayKey(date)
        gym.completedDays.remove(key)
        gym.skippedDays.insert(key)
        gym.socialBlockUntil = date.endOfDay
    }

    func undoGymSkip(on date: Date = Date()) {
        let key = NoorFormat.dayKey(date)
        gym.skippedDays.remove(key)
        if Calendar.current.isDateInToday(date) {
            gym.socialBlockUntil = nil
        }
    }

    func undoGymDone(on date: Date = Date()) {
        gym.completedDays.remove(NoorFormat.dayKey(date))
    }

    // MARK: Quran

    func refreshDailyQuranIfNeeded() {
        let today = NoorFormat.dayKey(Date())
        if quran.lastReadDay != today {
            quran.lastReadDay = today
            quran.versesReadToday = 0
        }
    }

    func toggleAyahRead(surah: Int, ayah: Int) {
        refreshDailyQuranIfNeeded()
        let key = String(surah)
        var set = quran.readAyahs[key] ?? []
        if set.contains(ayah) {
            set.remove(ayah)
            quran.versesReadToday = max(0, quran.versesReadToday - 1)
        } else {
            set.insert(ayah)
            quran.versesReadToday += 1
            quran.lastSurah = surah
            quran.lastAyah = ayah
        }
        quran.readAyahs[key] = set
    }

    func isAyahRead(surah: Int, ayah: Int) -> Bool {
        quran.isRead(surah: surah, ayah: ayah)
    }

    // MARK: Focus

    func logFocus(_ session: FocusSession) {
        focusSessions.insert(session, at: 0)
    }

    func focusMinutesToday() -> Int {
        let calendar = Calendar.current
        return focusSessions
            .filter { $0.completed && calendar.isDateInToday($0.startedAt) }
            .reduce(0) { $0 + $1.minutes }
    }

    func focusMinutesThisWeek() -> Int {
        let calendar = Calendar.current
        guard let weekStart = calendar.dateInterval(of: .weekOfYear, for: Date())?.start else { return 0 }
        return focusSessions
            .filter { $0.completed && $0.startedAt >= weekStart }
            .reduce(0) { $0 + $1.minutes }
    }
}
