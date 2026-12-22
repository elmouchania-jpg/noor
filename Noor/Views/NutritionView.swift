import SwiftUI

struct MealSheetContext: Identifiable {
    let meal: Meal
    let date: Date

    var id: String {
        "\(meal.rawValue)-\(NoorFormat.dayKey(date))"
    }
}

struct NutritionView: View {
    @EnvironmentObject private var store: AppStore

    @State private var selectedDate: Date = Calendar.current.startOfDay(for: Date())
    @State private var addContext: MealSheetContext?

    private var canGoForward: Bool {
        selectedDate < Date().startOfDay
    }

    private var dayTitle: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(selectedDate) { return "Vandaag" }
        if calendar.isDateInYesterday(selectedDate) { return "Gisteren" }
        return NoorFormat.longDate(selectedDate)
    }

    private var defaultMeal: Meal {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 0..<11: return .breakfast
        case 11..<15: return .lunch
        case 15..<21: return .dinner
        default: return .snack
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                ScreenHeader("Voeding", subtitle: "Wat je eet, telt mee") {
                    RoundIconButton(icon: "plus", tint: .white, background: NoorTheme.pine) {
                        addContext = MealSheetContext(meal: defaultMeal, date: selectedDate)
                    }
                    .accessibilityLabel("Voedsel toevoegen")
                }

                dateSwitcher
                calorieCard
                weekChart

                ForEach(Meal.allCases) { meal in
                    mealCard(meal)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .sheet(item: $addContext) { context in
            AddFoodSheet(meal: context.meal, date: context.date)
        }
    }

    private var dateSwitcher: some View {
        HStack(spacing: 12) {
            Button {
                let previous = selectedDate.addingDays(-1)
                selectedDate = previous
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(NoorTheme.ink)
                    .frame(width: 36, height: 36)
                    .background(Color.white)
                    .clipShape(Circle())
                    .shadow(color: Color.black.opacity(0.05), radius: 6, x: 0, y: 2)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Vorige dag")

            VStack(spacing: 1) {
                Text(dayTitle)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(NoorTheme.ink)
                Text(NoorFormat.shortDate(selectedDate))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(NoorTheme.inkSoft)
            }
            .frame(maxWidth: .infinity)

            Button {
                if canGoForward {
                    selectedDate = selectedDate.addingDays(1)
                }
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(canGoForward ? NoorTheme.ink : NoorTheme.line)
                    .frame(width: 36, height: 36)
                    .background(Color.white.opacity(canGoForward ? 1 : 0.5))
                    .clipShape(Circle())
                    .shadow(color: Color.black.opacity(canGoForward ? 0.05 : 0), radius: 6, x: 0, y: 2)
            }
            .buttonStyle(.plain)
            .disabled(!canGoForward)
            .accessibilityLabel("Volgende dag")
        }
    }

    private var calorieCard: some View {
        let calories = store.calories(on: selectedDate)
        let goal = max(1, store.settings.calorieGoal)
        let protein = store.protein(on: selectedDate)
        let proteinGoal = max(1, store.settings.proteinGoal)
        let over = calories > goal
        let difference = abs(goal - calories)

        return NoorCard {
            VStack(spacing: 16) {
                HStack(spacing: 18) {
                    ProgressRing(
                        progress: Double(calories) / Double(goal),
                        tint: over ? NoorTheme.coral : NoorTheme.emerald,
                        lineWidth: 11,
                        size: 126
                    ) {
                        VStack(spacing: 0) {
                            Text("\(calories)")
                                .font(.system(size: 26, weight: .bold, design: .rounded))
                                .foregroundStyle(NoorTheme.ink)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                            Text("kcal")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(NoorTheme.inkSoft)
                        }
                        .padding(.horizontal, 8)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text(over ? "Boven je dagdoel" : "Calorieën vandaag")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(NoorTheme.inkSoft)
                        Text("\(difference) kcal \(over ? "over" : "te gaan")")
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .foregroundStyle(over ? NoorTheme.coral : NoorTheme.ink)
                        Text("Doel: \(goal) kcal")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(NoorTheme.inkSoft)
                        TagView(
                            text: "\(Int(protein.rounded())) / \(Int(proteinGoal.rounded())) g eiwit",
                            icon: "bolt.fill",
                            tint: NoorTheme.teal
                        )
                        .padding(.top, 2)
                    }

                    Spacer(minLength: 0)
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Eiwit")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(NoorTheme.inkSoft)
                        Spacer()
                        Text("\(Int(protein.rounded())) van \(Int(proteinGoal.rounded())) g")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(NoorTheme.inkSoft)
                    }
                    ProgressBar(value: protein / proteinGoal, tint: NoorTheme.teal, height: 6)
                }
            }
        }
    }

    private var weekChart: some View {
        let today = Date().startOfDay
        let days = (0..<7).reversed().map { today.addingDays(-$0) }
        let values = days.map { store.calories(on: $0) }
        let goal = max(1, store.settings.calorieGoal)
        let peak = max(goal, values.max() ?? 0, 1)

        return NoorCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Laatste 7 dagen")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(NoorTheme.ink)
                    Spacer()
                    Text("doel \(goal) kcal")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(NoorTheme.inkSoft)
                }

                HStack(alignment: .bottom, spacing: 8) {
                    ForEach(Array(days.enumerated()), id: \.offset) { index, day in
                        let value = values[index]
                        let ratio = Double(value) / Double(peak)
                        let isToday = Calendar.current.isDateInToday(day)
                        VStack(spacing: 6) {
                            Text(value > 0 ? "\(value)" : "–")
                                .font(.system(size: 9, weight: .semibold, design: .rounded))
                                .foregroundStyle(NoorTheme.inkSoft)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(
                                    value > goal
                                        ? NoorTheme.coral
                                        : (isToday ? NoorTheme.emerald : NoorTheme.emerald.opacity(0.34))
                                )
                                .frame(height: max(6, 82 * ratio))
                            Text(NoorFormat.shortDay(day).prefix(2))
                                .font(.system(size: 10, weight: isToday ? .bold : .medium, design: .rounded))
                                .foregroundStyle(isToday ? NoorTheme.ink : NoorTheme.inkSoft)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .frame(height: 122, alignment: .bottom)
            }
        }
    }

    private func mealCard(_ meal: Meal) -> some View {
        let entries = store.foods(on: selectedDate, meal: meal)
        let total = entries.reduce(0) { $0 + $1.calories }

        return NoorCard(padding: 15) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    MealBadge(meal: meal)
                    Spacer()
                    if total > 0 {
                        Text("\(total) kcal")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(NoorTheme.ink)
                    }
                    Button {
                        addContext = MealSheetContext(meal: meal, date: selectedDate)
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(meal.tint)
                            .frame(width: 30, height: 30)
                            .background(meal.tint.opacity(0.12))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(meal.title) toevoegen")
                }

                if entries.isEmpty {
                    Button {
                        addContext = MealSheetContext(meal: meal, date: selectedDate)
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "plus.circle")
                            Text("Nog niets gelogd · voeg toe")
                        }
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(NoorTheme.inkSoft)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 6)
                    }
                    .buttonStyle(.plain)
                } else {
                    VStack(spacing: 0) {
                        ForEach(entries) { entry in
                            FoodRow(entry: entry) {
                                store.deleteFood(id: entry.id)
                            }
                            if entry.id != entries.last?.id {
                                Divider().overlay(NoorTheme.line)
                            }
                        }
                    }
                }
            }
        }
    }
}

private struct FoodRow: View {
    let entry: FoodEntry
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.name)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(NoorTheme.ink)
                    .lineLimit(2)
                if entry.protein > 0 {
                    Text("\(Int(entry.protein.rounded())) g eiwit")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(NoorTheme.inkSoft)
                }
            }
            Spacer(minLength: 6)
            Text("\(entry.calories) kcal")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(NoorTheme.ink)
            Menu {
                Button("Verwijder", role: .destructive, action: onDelete)
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(NoorTheme.inkSoft)
                    .frame(width: 28, height: 28)
                    .background(Color(hex: 0xF7F3EB))
                    .clipShape(Circle())
            }
        }
        .padding(.vertical, 9)
    }
}

struct AddFoodSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var caloriesText = ""
    @State private var proteinText = ""
    @State private var meal: Meal
    @State private var date: Date

    init(meal: Meal, date: Date) {
        _meal = State(initialValue: meal)
        _date = State(initialValue: date)
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var parsedCalories: Int {
        Int(caloriesText.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
    }

    private var parsedProtein: Double {
        let normalized = proteinText
            .replacingOccurrences(of: ",", with: ".")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return Double(normalized) ?? 0
    }

    private var canSave: Bool {
        !trimmedName.isEmpty && parsedCalories > 0
    }

    var body: some View {
        VStack(spacing: 0) {
            SheetHeader(
                title: "Voeding toevoegen",
                canSave: canSave,
                onClose: { dismiss() },
                onSave: { save() }
            )

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    FormField("Wat heb je gegeten?") {
                        TextField("Bijv. Kip met rijst", text: $name)
                    }

                    HStack(alignment: .top, spacing: 12) {
                        FormField("Calorieën") {
                            HStack(spacing: 6) {
                                TextField("0", text: $caloriesText)
                                    .keyboardType(.numberPad)
                                Text("kcal")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(NoorTheme.inkSoft)
                            }
                        }
                        FormField("Eiwit") {
                            HStack(spacing: 6) {
                                TextField("0", text: $proteinText)
                                    .keyboardType(.decimalPad)
                                Text("g")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(NoorTheme.inkSoft)
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("MAALTIJD")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .tracking(0.8)
                            .foregroundStyle(NoorTheme.inkSoft)

                        HStack(spacing: 8) {
                            ForEach(Meal.allCases) { item in
                                let isSelected = item == meal
                                Button {
                                    meal = item
                                } label: {
                                    VStack(spacing: 5) {
                                        Image(systemName: item.icon)
                                            .font(.system(size: 14, weight: .semibold))
                                        Text(item.title)
                                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                                    }
                                    .foregroundStyle(isSelected ? Color.white : NoorTheme.ink)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 11)
                                    .background(isSelected ? item.tint : Color.white)
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .stroke(isSelected ? Color.clear : NoorTheme.line, lineWidth: 1)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    HStack(spacing: 6) {
                        Image(systemName: "calendar")
                            .font(.system(size: 12, weight: .semibold))
                        Text("Voor \(NoorFormat.longDate(date))")
                            .font(.system(size: 13, weight: .medium))
                    }
                    .foregroundStyle(NoorTheme.inkSoft)
                }
                .padding(.horizontal, 20)
                .padding(.top, 4)
                .padding(.bottom, 30)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
        }
        .background(NoorBackground())
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    private func save() {
        guard canSave else { return }
        store.addFood(
            name: trimmedName,
            calories: parsedCalories,
            protein: max(0, parsedProtein),
            meal: meal,
            date: date
        )
        dismiss()
    }
}
