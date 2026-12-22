import SwiftUI

struct PlannerView: View {
    @EnvironmentObject private var store: AppStore
    @State private var selectedDate: Date = Calendar.current.startOfDay(for: Date())
    @State private var showAdd = false

    private var weekDays: [Date] {
        let start = Date().startOfDay
        return (0..<7).compactMap { Calendar.current.date(byAdding: .day, value: $0, to: start) }
    }

    private var dayTasks: [PlanTask] {
        store.tasks(on: selectedDate)
    }

    private var dayTitle: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(selectedDate) { return "Vandaag" }
        if calendar.isDateInTomorrow(selectedDate) { return "Morgen" }
        return NoorFormat.longDate(selectedDate)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                ScreenHeader("Planning", subtitle: "Plan je dag rustig en haalbaar") {
                    RoundIconButton(icon: "plus", tint: .white, background: NoorTheme.pine) {
                        showAdd = true
                    }
                    .accessibilityLabel("Nieuwe taak")
                }

                weekStrip
                progressCard

                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(dayTitle, actionTitle: "Nieuwe taak", action: { showAdd = true })
                    Text(summaryText)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(NoorTheme.inkSoft)
                        .padding(.top, -6)

                    if dayTasks.isEmpty {
                        EmptyStateCard(
                            icon: "calendar.badge.plus",
                            title: "Nog niets gepland",
                            message: "Kies een tijd, een taak en een categorie. Houd je dag licht en duidelijk.",
                            actionTitle: "Voeg een taak toe",
                            action: { showAdd = true }
                        )
                    } else {
                        VStack(spacing: 12) {
                            ForEach(dayTasks) { task in
                                PlannerTaskRow(task: task) {
                                    store.toggleTask(id: task.id)
                                } onDelete: {
                                    store.deleteTask(id: task.id)
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .sheet(isPresented: $showAdd) {
            AddTaskSheet(day: selectedDate)
        }
    }

    private var summaryText: String {
        let count = dayTasks.count
        if count == 0 { return "Geen taken gepland" }
        let minutes = dayTasks.reduce(0) { $0 + $1.durationMinutes }
        return "\(count) \(count == 1 ? "taak" : "taken") · \(NoorFormat.minutes(minutes)) gepland"
    }

    private var weekStrip: some View {
        HStack(spacing: 6) {
            ForEach(weekDays, id: \.self) { day in
                let isSelected = Calendar.current.isDate(day, inSameDayAs: selectedDate)
                let hasTasks = store.tasks.contains { Calendar.current.isDate($0.day, inSameDayAs: day) }
                Button {
                    selectedDate = day
                } label: {
                    VStack(spacing: 5) {
                        Text(NoorFormat.shortDay(day))
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .opacity(0.8)
                        Text("\(Calendar.current.component(.day, from: day))")
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                        Circle()
                            .fill(isSelected ? Color.white : (hasTasks ? NoorTheme.emerald : Color.clear))
                            .frame(width: 5, height: 5)
                    }
                    .foregroundStyle(isSelected ? Color.white : NoorTheme.ink)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background {
                        if isSelected {
                            LinearGradient(
                                colors: [NoorTheme.pine, NoorTheme.emerald],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        } else {
                            Color.white.opacity(0.8)
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .shadow(color: Color.black.opacity(isSelected ? 0.1 : 0.035), radius: 8, x: 0, y: 4)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(NoorFormat.longDate(day))")
                .accessibilityAddTraits(isSelected ? [.isSelected] : [])
            }
        }
    }

    private var progressCard: some View {
        let total = dayTasks.count
        let done = dayTasks.filter { $0.isDone }.count
        let progress = total == 0 ? 0 : Double(done) / Double(total)
        let planned = dayTasks.reduce(0) { $0 + $1.durationMinutes }

        return NoorCard {
            HStack(spacing: 16) {
                ProgressRing(
                    progress: progress,
                    tint: total > 0 && done == total ? NoorTheme.gold : NoorTheme.emerald,
                    lineWidth: 8,
                    size: 72
                ) {
                    Text("\(Int((progress * 100).rounded()))%")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(NoorTheme.ink)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(total > 0 && done == total ? "Dag afgerond" : "Voortgang van je dag")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(NoorTheme.ink)
                    Text(total == 0 ? "Plan je eerste taak." : "\(done) van \(total) taken afgerond")
                        .font(.system(size: 13))
                        .foregroundStyle(NoorTheme.inkSoft)
                    if planned > 0 {
                        TagView(text: "\(NoorFormat.minutes(planned)) gepland", icon: "clock", tint: NoorTheme.lavender)
                            .padding(.top, 3)
                    }
                }

                Spacer(minLength: 0)
            }
        }
    }
}

private struct PlannerTaskRow: View {
    let task: PlanTask
    let onToggle: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Button(action: onToggle) {
                Image(systemName: task.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 24, weight: .medium))
                    .foregroundStyle(task.isDone ? NoorTheme.emerald : NoorTheme.line)
            }
            .buttonStyle(.plain)
            .padding(.top, 1)
            .accessibilityLabel(task.isDone ? "Markeer als niet gedaan" : "Markeer als gedaan")

            VStack(alignment: .leading, spacing: 2) {
                Text(NoorFormat.time(task.startDate))
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(NoorTheme.ink)
                Text(NoorFormat.time(task.endDate))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(NoorTheme.inkSoft)
            }
            .frame(width: 46, alignment: .leading)

            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(task.isDone ? NoorTheme.line : task.category.tint)
                .frame(width: 4)
                .frame(minHeight: 54)

            VStack(alignment: .leading, spacing: 7) {
                Text(task.title)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(NoorTheme.ink)
                    .strikethrough(task.isDone, color: NoorTheme.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 6) {
                    TagView(text: task.category.title, icon: task.category.icon, tint: task.category.tint)
                    TagView(text: NoorFormat.minutes(task.durationMinutes), icon: "clock", tint: NoorTheme.inkSoft)
                }

                if !task.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text(task.note)
                        .font(.system(size: 13))
                        .foregroundStyle(NoorTheme.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Spacer(minLength: 0)

            Menu {
                Button("Verwijder taak", role: .destructive, action: onDelete)
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(NoorTheme.inkSoft)
                    .frame(width: 30, height: 30)
                    .background(Color(hex: 0xF7F3EB))
                    .clipShape(Circle())
            }
        }
        .padding(14)
        .background(Color.white.opacity(task.isDone ? 0.62 : 1))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 4)
    }
}

struct AddTaskSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var note = ""
    @State private var category: TaskCategory = .personal
    @State private var selectedDay: Date
    @State private var startTime: Date
    @State private var durationMinutes = 60

    init(day: Date) {
        let base = Calendar.current.startOfDay(for: day)
        _selectedDay = State(initialValue: base)
        _startTime = State(initialValue: Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: base) ?? base)
    }

    private var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        VStack(spacing: 0) {
            SheetHeader(
                title: "Nieuwe taak",
                canSave: !trimmedTitle.isEmpty,
                onClose: { dismiss() },
                onSave: { save() }
            )

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    FormField("Titel") {
                        TextField("Bijv. Wiskunde leren", text: $title)
                    }

                    FormField("Notitie (optioneel)") {
                        TextField("Wat ga je precies doen?", text: $note, axis: .vertical)
                            .lineLimit(2...4)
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
                            ForEach(TaskCategory.allCases) { item in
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
                                            .minimumScaleFactor(0.75)
                                    }
                                    .foregroundStyle(isSelected ? Color.white : NoorTheme.ink)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 11)
                                    .padding(.horizontal, 6)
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
                            DatePicker("Datum", selection: $selectedDay, displayedComponents: .date)
                                .labelsHidden()
                        }
                        FormField("Starttijd") {
                            DatePicker("Starttijd", selection: $startTime, displayedComponents: .hourAndMinute)
                                .labelsHidden()
                        }
                    }

                    FormField("Duur") {
                        Stepper(value: $durationMinutes, in: 15...360, step: 15) {
                            Text(NoorFormat.minutes(durationMinutes))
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
    }

    private func save() {
        guard !trimmedTitle.isEmpty else { return }
        let components = Calendar.current.dateComponents([.hour, .minute], from: startTime)
        let minutes = (components.hour ?? 9) * 60 + (components.minute ?? 0)
        store.addTask(
            title: trimmedTitle,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines),
            day: selectedDay,
            startMinutes: minutes,
            durationMinutes: durationMinutes,
            category: category
        )
        dismiss()
    }
}
