import SwiftUI
import Combine

struct TodayView: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var prayerService: PrayerService
    @EnvironmentObject private var healthService: HealthService
    @EnvironmentObject private var screenTime: ScreenTimeManager

    let onOpenQuran: () -> Void
    let onOpenSettings: () -> Void
    let onOpenPlanner: () -> Void
    let onOpenFocus: () -> Void
    let onRefreshPrayers: () -> Void

    @State private var now = Date()
    private let ticker = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    private var todayTasks: [PlanTask] {
        store.tasks(on: now)
    }

    private var firstName: String {
        let trimmed = store.settings.name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Vriend" : trimmed
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                prayerCard
                gymCard
                quickStats
                quranCard
                todayPlan
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .onReceive(ticker) { value in
            now = value
        }
        .onAppear {
            store.refreshDailyQuranIfNeeded()
        }
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("\(NoorFormat.greeting(for: now)), \(firstName)")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(NoorTheme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                HStack(spacing: 6) {
                    Text(NoorFormat.longDate(now))
                    if let hijri = prayerService.today?.hijriDate {
                        Text("·")
                        Text(hijri)
                    }
                }
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(NoorTheme.inkSoft)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 4)
            RoundIconButton(icon: "gearshape.fill", tint: NoorTheme.ink) {
                onOpenSettings()
            }
            .accessibilityLabel("Instellingen")
        }
    }

    // MARK: Prayer card

    private var prayerCard: some View {
        ZStack(alignment: .topTrailing) {
            LinearGradient(
                colors: [Color(hex: 0x0B3F35), NoorTheme.pine, NoorTheme.emerald],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Circle()
                .fill(Color.white.opacity(0.055))
                .frame(width: 200, height: 200)
                .offset(x: 70, y: -95)
            Circle()
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
                .frame(width: 250, height: 250)
                .offset(x: 100, y: -120)

            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 6) {
                    Image(systemName: "moon.stars.fill")
                        .font(.system(size: 11, weight: .semibold))
                    Text("GEBEDSTIJDEN")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .tracking(0.9)
                    Spacer()
                    Image(systemName: "location.fill")
                        .font(.system(size: 10, weight: .semibold))
                    Text(prayerService.placeName)
                        .lineLimit(1)
                }
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.white.opacity(0.78))

                if let next = prayerService.nextPrayer(after: now) {
                    HStack(alignment: .center) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(next.isTomorrow ? "Volgende gebed · morgen" : "Volgende gebed")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Color.white.opacity(0.72))
                            Text(next.moment.name)
                                .font(.system(size: 34, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 3) {
                            Text(NoorFormat.time(next.moment.time))
                                .font(.system(size: 26, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Text(NoorFormat.countdown(from: now, to: next.moment.time))
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(NoorTheme.goldSoft)
                        }
                    }

                    HStack(spacing: 6) {
                        ForEach(prayerService.moments(for: now)) { moment in
                            let isNext = !next.isTomorrow && moment.name == next.moment.name
                            VStack(spacing: 3) {
                                Text(PrayerService.arabicNames[moment.name] ?? moment.name)
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(.white)
                                Text(NoorFormat.time(moment.time))
                                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.9))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(isNext ? Color.white.opacity(0.18) : Color.clear)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }
                } else if prayerService.isLoading || prayerService.errorMessage == nil {
                    HStack(spacing: 10) {
                        ProgressView()
                            .tint(.white)
                        Text("Gebedstijden laden...")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(.white.opacity(0.85))
                    }
                    .frame(maxWidth: .infinity, minHeight: 86, alignment: .leading)
                } else {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(prayerService.errorMessage ?? "Gebedstijden konden niet worden geladen.")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(.white.opacity(0.88))
                            .fixedSize(horizontal: false, vertical: true)
                        Button {
                            onRefreshPrayers()
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "arrow.clockwise")
                                Text("Opnieuw proberen")
                            }
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.vertical, 9)
                            .padding(.horizontal, 14)
                            .background(Color.white.opacity(0.16))
                            .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                    .frame(maxWidth: .infinity, minHeight: 86, alignment: .leading)
                }
            }
            .padding(20)
        }
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: NoorTheme.pine.opacity(0.22), radius: 18, x: 0, y: 10)
    }

    // MARK: Gym card

    private var gymCard: some View {
        let status = store.gym.status(on: now)
        return NoorCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top, spacing: 12) {
                    IconBadge(
                        icon: "dumbbell.fill",
                        tint: status == .skipped ? NoorTheme.coral : NoorTheme.emerald,
                        size: 42,
                        filled: status == .done
                    )
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Gym vandaag")
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                            .foregroundStyle(NoorTheme.ink)
                        Text(gymSubtitle(status))
                            .font(.system(size: 13))
                            .foregroundStyle(NoorTheme.inkSoft)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 4)
                    if status == .done {
                        TagView(text: "Gedaan", icon: "checkmark", tint: NoorTheme.emerald)
                    } else if status == .skipped {
                        TagView(text: "Geskipt", icon: "xmark", tint: NoorTheme.coral)
                    }
                }

                switch status {
                case .none:
                    HStack(spacing: 10) {
                        Button {
                            completeGym()
                        } label: {
                            Label("Gym gedaan", systemImage: "checkmark")
                        }
                        .buttonStyle(PrimaryButtonStyle())

                        Button {
                            skipGym()
                        } label: {
                            Label("Geskipt", systemImage: "xmark")
                        }
                        .buttonStyle(SecondaryButtonStyle(tint: NoorTheme.coral))
                    }

                case .done:
                    Button("Ongedaan maken") {
                        store.undoGymDone(on: now)
                    }
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(NoorTheme.inkSoft)

                case .skipped:
                    skippedGymDetails
                }
            }
        }
    }

    private func gymSubtitle(_ status: GymState.Status) -> String {
        switch status {
        case .none:
            return "Sla je over? Dan gaan je sociale media de hele dag op slot, behalve WhatsApp."
        case .done:
            return "Mooi werk. Je training staat erop."
        case .skipped:
            return "Je sociale media staan uit tot 23:59. WhatsApp blijft beschikbaar."
        }
    }

    @ViewBuilder
    private var skippedGymDetails: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: screenTime.isShielding ? "checkmark.shield.fill" : "shield.lefthalf.filled")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(screenTime.isShielding ? NoorTheme.emerald : NoorTheme.coral)
                VStack(alignment: .leading, spacing: 2) {
                    Text(blockStatusTitle)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(NoorTheme.ink)
                    Text(blockStatusDetail)
                        .font(.system(size: 12))
                        .foregroundStyle(NoorTheme.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background((screenTime.isShielding ? NoorTheme.emerald : NoorTheme.coral).opacity(0.09))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

            HStack(spacing: 10) {
                if ScreenTimeManager.isSupported && !screenTime.isAuthorized {
                    Button {
                        enableGymBlock()
                    } label: {
                        Label("Zet blokkade aan", systemImage: "lock.fill")
                    }
                    .buttonStyle(PrimaryButtonStyle(tint: NoorTheme.coral))
                } else if ScreenTimeManager.isSupported && !screenTime.hasSelection {
                    Button {
                        onOpenFocus()
                    } label: {
                        Label("Kies sociale apps", systemImage: "apps.iphone")
                    }
                    .buttonStyle(PrimaryButtonStyle(tint: NoorTheme.coral))
                } else if !ScreenTimeManager.isSupported {
                    Button {
                        onOpenFocus()
                    } label: {
                        Label("Bekijk blokkade", systemImage: "shield.fill")
                    }
                    .buttonStyle(SecondaryButtonStyle(tint: NoorTheme.coral))
                } else {
                    Button {
                        onOpenFocus()
                    } label: {
                        Label("Blokkade-instellingen", systemImage: "gearshape.fill")
                    }
                    .buttonStyle(SecondaryButtonStyle(tint: NoorTheme.coral))
                }
            }

            Button("Toch gegaan? Ongedaan maken") {
                undoSkip()
            }
            .font(.system(size: 13, weight: .semibold, design: .rounded))
            .foregroundStyle(NoorTheme.inkSoft)
        }
    }

    private var blockStatusTitle: String {
        if !ScreenTimeManager.isSupported { return "Blokkade niet ingeschakeld" }
        if screenTime.isShielding { return "Blokkade is actief" }
        if !screenTime.isAuthorized { return "Schermtijd-toestemming nodig" }
        if !screenTime.hasSelection { return "Nog geen sociale apps gekozen" }
        return "Blokkade is voorbereid"
    }

    private var blockStatusDetail: String {
        if !ScreenTimeManager.isSupported {
            return "Apple laat apps niet toe om andere apps te sluiten. Zet de Schermtijd-module aan met Apple's Family Controls-toestemming. Zie Focus voor uitleg."
        }
        if screenTime.isShielding {
            return "Al je gekozen apps zijn afgeschermd, ook als je ze opnieuw opent. WhatsApp blijft open als je die niet hebt gekozen."
        }
        if !screenTime.isAuthorized {
            return "Geef Noor toestemming in Schermtijd. Daarna kun je je sociale apps kiezen, behalve WhatsApp."
        }
        if !screenTime.hasSelection {
            return "Kies je sociale apps in Focus. Laat WhatsApp uit. Noor blokkeert ze dan automatisch tot 23:59."
        }
        return "De blokkade start zodra de app opnieuw controleert."
    }

    private func completeGym() {
        store.markGymDone(on: now)
        screenTime.setGymBlock(until: nil)
        NotificationService.cancelGymBlockEnd()
    }

    private func skipGym() {
        store.markGymSkipped(on: now)
        let until = store.gym.socialBlockUntil ?? now.endOfDay
        NotificationService.scheduleGymBlockEnd(at: until)
        Task {
            if ScreenTimeManager.isSupported {
                await screenTime.requestAuthorization()
                screenTime.setGymBlock(until: until)
            }
        }
    }

    private func enableGymBlock() {
        Task {
            await screenTime.requestAuthorization()
            screenTime.setGymBlock(until: store.gym.socialBlockUntil)
        }
    }

    private func undoSkip() {
        store.undoGymSkip(on: now)
        screenTime.setGymBlock(until: nil)
        NotificationService.cancelGymBlockEnd()
    }

    // MARK: Quick stats

    private var quickStats: some View {
        let calories = store.calories(on: now)
        let calorieGoal = max(1, store.settings.calorieGoal)
        let spent = store.expenses(inMonthOf: now)
        let budget = max(1, store.settings.monthlyBudget)
        let doneCount = todayTasks.filter { $0.isDone }.count
        let totalCount = todayTasks.count
        let stepGoal = max(1, store.settings.stepGoal)

        return LazyVGrid(
            columns: [
                GridItem(.flexible(), spacing: 12),
                GridItem(.flexible(), spacing: 12)
            ],
            spacing: 12
        ) {
            StatTile(
                icon: "flame.fill",
                title: "CALORIEËN",
                value: "\(calories) kcal",
                detail: "van \(calorieGoal) kcal",
                progress: Double(calories) / Double(calorieGoal),
                tint: NoorTheme.emerald
            )

            StatTile(
                icon: "creditcard.fill",
                title: "GELD",
                value: NoorFormat.currency(spent),
                detail: "van \(NoorFormat.currency(budget)) deze maand",
                progress: spent / budget,
                tint: NoorTheme.gold
            )

            StatTile(
                icon: "checklist",
                title: "PLANNING",
                value: totalCount == 0 ? "0" : "\(doneCount)/\(totalCount)",
                detail: totalCount == 0 ? "Nog geen taken" : "taken afgerond",
                progress: totalCount == 0 ? 0 : Double(doneCount) / Double(totalCount),
                tint: NoorTheme.lavender
            )

            StatTile(
                icon: "figure.walk",
                title: "STAPPEN",
                value: NoorFormat.number(healthService.steps),
                detail: healthService.isAuthorized ? "van \(NoorFormat.number(stepGoal)) stappen" : "Tik om te koppelen",
                progress: Double(healthService.steps) / Double(stepGoal),
                tint: NoorTheme.teal
            )
            .contentShape(Rectangle())
            .onTapGesture {
                Task {
                    await healthService.requestAccessAndRefresh()
                }
            }
        }
    }

    // MARK: Quran card

    private var quranCard: some View {
        let goal = max(1, store.settings.quranDailyGoal)
        let read = store.quran.versesReadToday
        return NoorCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .center, spacing: 12) {
                    IconBadge(icon: "book.closed.fill", tint: NoorTheme.gold, size: 42)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Quran")
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                            .foregroundStyle(NoorTheme.ink)
                        Text("Laatst gelezen: surah \(store.quran.lastSurah), ayah \(store.quran.lastAyah)")
                            .font(.system(size: 13))
                            .foregroundStyle(NoorTheme.inkSoft)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 4)
                    Button {
                        onOpenQuran()
                    } label: {
                        HStack(spacing: 4) {
                            Text("Lees verder")
                            Image(systemName: "arrow.right")
                        }
                    }
                    .buttonStyle(ChipButtonStyle(tint: NoorTheme.pine))
                }

                ProgressBar(value: Double(read) / Double(goal), tint: NoorTheme.gold, height: 7)

                HStack {
                    Text("\(read) van \(goal) ayat vandaag")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(NoorTheme.inkSoft)
                    Spacer()
                    if read >= goal {
                        Text("Doel gehaald")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(NoorTheme.emerald)
                    }
                }
            }
        }
    }

    // MARK: Today's plan

    private var todayPlan: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader("Planning van vandaag", actionTitle: "Open planner", action: onOpenPlanner)

            if todayTasks.isEmpty {
                EmptyStateCard(
                    icon: "calendar.badge.plus",
                    title: "Je dag is nog leeg",
                    message: "Een rustige dag mag. Wil je structuur? Voeg je eerste taak toe.",
                    actionTitle: "Plan een taak",
                    action: onOpenPlanner
                )
            } else {
                VStack(spacing: 10) {
                    ForEach(todayTasks) { task in
                        TodayTaskRow(task: task) {
                            store.toggleTask(id: task.id)
                        }
                    }
                }
            }
        }
    }
}

private struct TodayTaskRow: View {
    let task: PlanTask
    let onToggle: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(task.isDone ? NoorTheme.line : task.category.tint)
                .frame(width: 4, height: 40)

            VStack(alignment: .leading, spacing: 3) {
                Text(task.title)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(NoorTheme.ink)
                    .strikethrough(task.isDone, color: NoorTheme.inkSoft)
                    .lineLimit(1)
                Text("\(task.timeRange) · \(task.category.title)")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(NoorTheme.inkSoft)
                    .lineLimit(1)
            }

            Spacer(minLength: 6)

            Button(action: onToggle) {
                Image(systemName: task.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 24, weight: .medium))
                    .foregroundStyle(task.isDone ? NoorTheme.emerald : NoorTheme.line)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(task.isDone ? "Markeer als niet gedaan" : "Markeer als gedaan")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Color.white.opacity(task.isDone ? 0.6 : 1))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: Color.black.opacity(0.035), radius: 8, x: 0, y: 3)
        .opacity(task.isDone ? 0.7 : 1)
    }
}
