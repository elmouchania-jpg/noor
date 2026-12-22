import SwiftUI

struct MoneyView: View {
    @EnvironmentObject private var store: AppStore
    @State private var selectedMonth: Date = Date()
    @State private var showAdd = false

    private var currentMonthStart: Date {
        Calendar.current.dateInterval(of: .month, for: Date())?.start ?? Date()
    }

    private var monthStart: Date {
        Calendar.current.dateInterval(of: .month, for: selectedMonth)?.start ?? selectedMonth
    }

    private var canGoForward: Bool {
        monthStart < currentMonthStart
    }

    private var monthTitle: String {
        if Calendar.current.isDate(selectedMonth, equalTo: Date(), toGranularity: .month) {
            return "Deze maand"
        }
        return NoorFormat.monthTitle(selectedMonth)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                ScreenHeader("Geld", subtitle: "Overzicht zonder stress") {
                    RoundIconButton(icon: "plus", tint: .white, background: NoorTheme.pine) {
                        showAdd = true
                    }
                    .accessibilityLabel("Nieuwe transactie")
                }

                monthSwitcher
                balanceCard
                categoryCard
                transactionsSection
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .sheet(isPresented: $showAdd) {
            AddMoneySheet()
        }
    }

    private var monthSwitcher: some View {
        HStack(spacing: 12) {
            Button {
                selectedMonth = monthStart.addingDays(-1)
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
            .accessibilityLabel("Vorige maand")

            VStack(spacing: 1) {
                Text(monthTitle)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(NoorTheme.ink)
                Text(NoorFormat.monthTitle(monthStart))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(NoorTheme.inkSoft)
            }
            .frame(maxWidth: .infinity)

            Button {
                if canGoForward {
                    selectedMonth = monthStart.addingDays(32)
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
            .accessibilityLabel("Volgende maand")
        }
    }

    private var balanceCard: some View {
        let income = store.income(inMonthOf: monthStart)
        let expenses = store.expenses(inMonthOf: monthStart)
        let balance = income - expenses
        let budget = max(1, store.settings.monthlyBudget)
        let remaining = budget - expenses

        return NoorCard {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("SALDO DEZE MAAND")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .tracking(0.8)
                        .foregroundStyle(NoorTheme.inkSoft)
                    Text(NoorFormat.currency(balance))
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .foregroundStyle(balance < 0 ? NoorTheme.coral : NoorTheme.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }

                HStack(spacing: 10) {
                    moneySummary(
                        title: "Inkomsten",
                        amount: income,
                        icon: "arrow.down.left",
                        tint: NoorTheme.emerald
                    )
                    moneySummary(
                        title: "Uitgaven",
                        amount: expenses,
                        icon: "arrow.up.right",
                        tint: NoorTheme.coral
                    )
                }

                VStack(alignment: .leading, spacing: 7) {
                    HStack {
                        Text("Maandbudget")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(NoorTheme.inkSoft)
                        Spacer()
                        Text("\(NoorFormat.currency(expenses)) van \(NoorFormat.currency(budget))")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(NoorTheme.inkSoft)
                    }
                    ProgressBar(
                        value: expenses / budget,
                        tint: remaining < 0 ? NoorTheme.coral : NoorTheme.gold,
                        height: 8
                    )
                    Text(remaining >= 0
                         ? "Nog \(NoorFormat.currency(remaining)) over dit budget"
                         : "\(NoorFormat.currency(-remaining)) over je budget")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(remaining < 0 ? NoorTheme.coral : NoorTheme.emerald)
                }
            }
        }
    }

    private func moneySummary(title: String, amount: Double, icon: String, tint: Color) -> some View {
        HStack(spacing: 9) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(tint)
                .frame(width: 28, height: 28)
                .background(tint.opacity(0.13))
                .clipShape(Circle())
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(NoorTheme.inkSoft)
                Text(NoorFormat.currency(amount))
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(NoorTheme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .frame(maxWidth: .infinity)
        .background(Color(hex: 0xF7F3EB))
        .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
    }

    private var categoryCard: some View {
        let categories = store.expensesByCategory(inMonthOf: monthStart)
        let peak = categories.first?.total ?? 1

        return Group {
            if !categories.isEmpty {
                NoorCard {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Uitgaven per categorie")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(NoorTheme.ink)

                        ForEach(Array(categories.prefix(5).enumerated()), id: \.offset) { index, item in
                            VStack(spacing: 7) {
                                HStack(spacing: 10) {
                                    IconBadge(icon: item.category.icon, tint: item.category.tint, size: 32)
                                    Text(item.category.title)
                                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                                        .foregroundStyle(NoorTheme.ink)
                                    Spacer()
                                    Text(NoorFormat.currency(item.total))
                                        .font(.system(size: 14, weight: .bold, design: .rounded))
                                        .foregroundStyle(NoorTheme.ink)
                                }
                                ProgressBar(value: item.total / peak, tint: item.category.tint, height: 5)
                            }
                            if index < min(categories.count, 5) - 1 {
                                Spacer().frame(height: 2)
                            }
                        }
                    }
                }
            }
        }
    }

    private var transactionsSection: some View {
        let entries = store.money(inMonthOf: monthStart)

        return VStack(alignment: .leading, spacing: 12) {
            SectionHeader("Transacties", actionTitle: "Nieuwe transactie", action: { showAdd = true })

            if entries.isEmpty {
                EmptyStateCard(
                    icon: "creditcard",
                    title: "Nog geen transacties",
                    message: "Log je uitgaven en inkomsten. Zo zie je direct waar je geld naartoe gaat.",
                    actionTitle: "Voeg een transactie toe",
                    action: { showAdd = true }
                )
            } else {
                VStack(spacing: 10) {
                    ForEach(entries) { entry in
                        MoneyRow(entry: entry) {
                            store.deleteMoney(id: entry.id)
                        }
                    }
                }
            }
        }
    }
}

private struct MoneyRow: View {
    let entry: MoneyEntry
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            IconBadge(icon: entry.category.icon, tint: entry.category.tint, size: 40)

            VStack(alignment: .leading, spacing: 2) {
                Text(entry.title)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(NoorTheme.ink)
                    .lineLimit(1)
                Text("\(entry.category.title) · \(NoorFormat.shortDate(entry.date))")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(NoorTheme.inkSoft)
                    .lineLimit(1)
            }

            Spacer(minLength: 6)

            Text("\(entry.kind == .income ? "+" : "−") \(NoorFormat.currency(entry.amount))")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(entry.kind == .income ? NoorTheme.emerald : NoorTheme.coral)
                .lineLimit(1)
                .minimumScaleFactor(0.75)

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
        .padding(.horizontal, 13)
        .padding(.vertical, 11)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: Color.black.opacity(0.035), radius: 8, x: 0, y: 3)
    }
}

struct AddMoneySheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var kind: MoneyKind = .expense
    @State private var title = ""
    @State private var amountText = ""
    @State private var category: MoneyCategory = .groceries
    @State private var date = Date()
    @State private var note = ""

    private var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var parsedAmount: Double {
        let normalized = amountText
            .replacingOccurrences(of: ",", with: ".")
            .replacingOccurrences(of: " ", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return Double(normalized) ?? 0
    }

    private var canSave: Bool {
        !trimmedTitle.isEmpty && parsedAmount > 0
    }

    private var categories: [MoneyCategory] {
        MoneyCategory.options(for: kind)
    }

    var body: some View {
        VStack(spacing: 0) {
            SheetHeader(
                title: "Nieuwe transactie",
                canSave: canSave,
                onClose: { dismiss() },
                onSave: { save() }
            )

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 8) {
                        ForEach(MoneyKind.allCases) { item in
                            let isSelected = item == kind
                            Button {
                                kind = item
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: item == .expense ? "arrow.up.right" : "arrow.down.left")
                                        .font(.system(size: 12, weight: .bold))
                                    Text(item.title)
                                        .font(.system(size: 14, weight: .bold, design: .rounded))
                                }
                                .foregroundStyle(isSelected ? Color.white : NoorTheme.ink)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(isSelected ? (item == .expense ? NoorTheme.coral : NoorTheme.emerald) : Color.white)
                                .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                                        .stroke(isSelected ? Color.clear : NoorTheme.line, lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    FormField("Bedrag") {
                        HStack(spacing: 6) {
                            Text("€")
                                .font(.system(size: 18, weight: .bold, design: .rounded))
                                .foregroundStyle(NoorTheme.inkSoft)
                            TextField("0,00", text: $amountText)
                                .keyboardType(.decimalPad)
                                .font(.system(size: 22, weight: .bold, design: .rounded))
                        }
                    }

                    FormField("Waarvoor?") {
                        TextField("Bijv. Boodschappen", text: $title)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("CATEGORIE")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .tracking(0.8)
                            .foregroundStyle(NoorTheme.inkSoft)

                        LazyVGrid(
                            columns: [
                                GridItem(.flexible(), spacing: 8),
                                GridItem(.flexible(), spacing: 8),
                                GridItem(.flexible(), spacing: 8)
                            ],
                            spacing: 8
                        ) {
                            ForEach(categories) { item in
                                let isSelected = item == category
                                Button {
                                    category = item
                                } label: {
                                    HStack(spacing: 5) {
                                        Image(systemName: item.icon)
                                            .font(.system(size: 11, weight: .semibold))
                                        Text(item.title)
                                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.7)
                                    }
                                    .foregroundStyle(isSelected ? Color.white : NoorTheme.ink)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 11)
                                    .padding(.horizontal, 5)
                                    .background(isSelected ? item.tint : Color.white)
                                    .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                                            .stroke(isSelected ? Color.clear : NoorTheme.line, lineWidth: 1)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    HStack(alignment: .top, spacing: 12) {
                        FormField("Datum") {
                            DatePicker("Datum", selection: $date, displayedComponents: .date)
                                .labelsHidden()
                        }
                        FormField("Notitie (optioneel)") {
                            TextField("Bijv. Avondeten", text: $note)
                        }
                    }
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
        .onChange(of: kind) { _, newValue in
            let options = MoneyCategory.options(for: newValue)
            if !options.contains(category) {
                category = options.first ?? .other
            }
        }
    }

    private func save() {
        guard canSave else { return }
        store.addMoney(
            title: trimmedTitle,
            amount: parsedAmount,
            kind: kind,
            category: category,
            date: date,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        dismiss()
    }
}
