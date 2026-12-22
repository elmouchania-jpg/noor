import SwiftUI
import Combine

#if SCREEN_TIME_ENABLED
import FamilyControls
#endif

struct FocusView: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var focusTimer: FocusTimer
    @EnvironmentObject private var screenTime: ScreenTimeManager

    let onOpenSettings: () -> Void

    @State private var now = Date()
    private let ticker = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    var body: some View {
        #if SCREEN_TIME_ENABLED
        content
            .familyActivityPicker(
                isPresented: $screenTime.isPickerPresented,
                selection: $screenTime.selection
            )
        #else
        content
        #endif
    }

    private var content: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                ScreenHeader("Focus", subtitle: "Eén ding tegelijk, zonder afleiding") {
                    RoundIconButton(icon: "gearshape.fill") {
                        onOpenSettings()
                    }
                    .accessibilityLabel("Instellingen")
                }

                timerCard
                blockingCard
                gymRuleCard
                historySection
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
            screenTime.setGymBlock(until: store.gym.socialBlockUntil)
        }
    }

    // MARK: Timer

    private var presets: [Int] {
        Array(Set([15, 25, 45, 60, store.settings.focusMinutes])).sorted()
    }

    private var statusText: String {
        if focusTimer.justCompleted { return "Voltooid" }
        if focusTimer.isRunning { return "Bezig..." }
        if focusTimer.isPaused { return "Gepauzeerd" }
        return "Klaar om te starten"
    }

    private var timerCard: some View {
        ZStack(alignment: .topTrailing) {
            LinearGradient(
                colors: [Color(hex: 0x0B3F35), NoorTheme.pine, NoorTheme.emerald],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Circle()
                .fill(Color.white.opacity(0.055))
                .frame(width: 220, height: 220)
                .offset(x: 90, y: -110)

            VStack(spacing: 16) {
                HStack {
                    HStack(spacing: 6) {
                        Image(systemName: "timer")
                            .font(.system(size: 11, weight: .semibold))
                        Text("FOCUSMODUS")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .tracking(0.9)
                    }
                    .foregroundStyle(Color.white.opacity(0.8))

                    Spacer()

                    if screenTime.isShielding {
                        TagView(text: "Apps geblokkeerd", icon: "lock.fill", tint: NoorTheme.goldSoft)
                    }
                }

                ProgressRing(
                    progress: focusTimer.progress,
                    tint: focusTimer.justCompleted ? NoorTheme.gold : Color.white,
                    lineWidth: 9,
                    size: 212
                ) {
                    VStack(spacing: 4) {
                        Text(focusTimer.formatTime(focusTimer.remainingSeconds))
                            .font(.system(size: 46, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                        Text(statusText)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(NoorTheme.goldSoft)
                    }
                }

                TextField("Waar werk je aan?", text: $focusTimer.label)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .tint(.white)
                    .multilineTextAlignment(.center)
                    .padding(.vertical, 11)
                    .padding(.horizontal, 14)
                    .background(Color.white.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .disabled(focusTimer.isActive)

                if !focusTimer.isActive {
                    HStack(spacing: 7) {
                        ForEach(presets, id: \.self) { minutes in
                            let isSelected = focusTimer.selectedMinutes == minutes
                            Button {
                                focusTimer.select(minutes: minutes)
                            } label: {
                                Text("\(minutes) min")
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundStyle(isSelected ? NoorTheme.pine : Color.white.opacity(0.9))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 9)
                                    .background(isSelected ? Color.white : Color.white.opacity(0.12))
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                HStack(spacing: 10) {
                    Button {
                        primaryAction()
                    } label: {
                        HStack(spacing: 7) {
                            Image(systemName: primaryIcon)
                                .font(.system(size: 14, weight: .bold))
                            Text(primaryTitle)
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                        }
                        .foregroundStyle(NoorTheme.pine)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    if focusTimer.isActive {
                        Button {
                            focusTimer.reset()
                        } label: {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 50, height: 50)
                                .background(Color.white.opacity(0.14))
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Reset timer")
                    }
                }
            }
            .padding(20)
        }
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: NoorTheme.pine.opacity(0.22), radius: 18, x: 0, y: 10)
    }

    private var primaryTitle: String {
        if focusTimer.justCompleted { return "Nog een sessie" }
        if focusTimer.isRunning { return "Pauzeer" }
        if focusTimer.isPaused { return "Hervat" }
        return "Start focus"
    }

    private var primaryIcon: String {
        if focusTimer.justCompleted { return "arrow.clockwise" }
        if focusTimer.isRunning { return "pause.fill" }
        return "play.fill"
    }

    private func primaryAction() {
        if focusTimer.isRunning {
            focusTimer.pause()
        } else {
            focusTimer.start()
        }
    }

    // MARK: Blocking

    private var blockingCard: some View {
        NoorCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 12) {
                    IconBadge(icon: "shield.lefthalf.filled", tint: NoorTheme.emerald, size: 42)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Apps blokkeren")
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                            .foregroundStyle(NoorTheme.ink)
                        Text("Kies je sociale apps. Laat WhatsApp uit.")
                            .font(.system(size: 13))
                            .foregroundStyle(NoorTheme.inkSoft)
                    }
                    Spacer(minLength: 4)
                    if screenTime.isShielding {
                        TagView(text: "Actief", icon: "lock.fill", tint: NoorTheme.emerald)
                    }
                }

                if ScreenTimeManager.isSupported {
                    HStack(spacing: 7) {
                        TagView(
                            text: screenTime.isAuthorized ? "Schermtijd gekoppeld" : "Toestemming nodig",
                            icon: screenTime.isAuthorized ? "checkmark" : "exclamationmark",
                            tint: screenTime.isAuthorized ? NoorTheme.emerald : NoorTheme.gold
                        )
                        if screenTime.hasSelection {
                            TagView(text: "Apps gekozen", icon: "apps.iphone", tint: NoorTheme.lavender)
                        }
                    }

                    Text("Tijdens een focussessie en na een gemiste gymdag schermt Noor je gekozen apps af. Ze blijven dicht als je ze opnieuw opent. WhatsApp blijft open als je die niet kiest. Na afloop krijg je een melding; open Noor om de blokkade op te heffen.")
                        .font(.system(size: 13))
                        .foregroundStyle(NoorTheme.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)

                    Button {
                        Task {
                            await screenTime.prepareToChooseApps()
                        }
                    } label: {
                        Label(
                            screenTime.hasSelection ? "Wijzig apps" : "Kies sociale apps",
                            systemImage: "apps.iphone"
                        )
                    }
                    .buttonStyle(PrimaryButtonStyle())

                    if let error = screenTime.lastError {
                        Text(error)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(NoorTheme.coral)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } else {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "info.circle.fill")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(NoorTheme.gold)
                            .padding(.top, 1)
                        Text("De echte app-blokkade staat nog niet aan in deze build. Apple moet de Family Controls-toestemming voor Noor goedkeuren. De focustimer, je planning en je gym-regel werken wel.")
                            .font(.system(size: 13))
                            .foregroundStyle(NoorTheme.inkSoft)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(NoorTheme.gold.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }
        }
    }

    // MARK: Gym rule

    private var gymRuleCard: some View {
        let active = store.gym.isBlockActive(at: now)
        let status = store.gym.status(on: now)

        return NoorCard {
            VStack(alignment: .leading, spacing: 11) {
                HStack(alignment: .top, spacing: 12) {
                    IconBadge(
                        icon: "dumbbell.fill",
                        tint: active ? NoorTheme.coral : NoorTheme.inkSoft,
                        size: 42
                    )
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Gym-regel")
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                            .foregroundStyle(NoorTheme.ink)
                        Text(status == .skipped ? "Je bent vandaag niet gegaan." : "Mis je een training?")
                            .font(.system(size: 13))
                            .foregroundStyle(NoorTheme.inkSoft)
                    }
                    Spacer(minLength: 4)
                    if active {
                        TagView(text: "Actief", icon: "lock.fill", tint: NoorTheme.coral)
                    }
                }

                Text("Sla je gym over? Dan gaan je sociale apps de hele dag dicht, behalve WhatsApp. Je krijgt een melding om 23:59. Open daarna Noor om je apps weer vrij te geven.")
                    .font(.system(size: 13))
                    .foregroundStyle(NoorTheme.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)

                if active {
                    HStack(spacing: 7) {
                        Image(systemName: "clock.fill")
                            .font(.system(size: 12, weight: .semibold))
                        Text("Nog actief tot \(NoorFormat.time(store.gym.socialBlockUntil ?? now.endOfDay))")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(NoorTheme.coral)
                    .padding(.vertical, 9)
                    .padding(.horizontal, 12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(NoorTheme.coral.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                }
            }
        }
    }

    // MARK: History

    private var historySection: some View {
        let sessions = Array(store.focusSessions.prefix(6))

        return VStack(alignment: .leading, spacing: 12) {
            SectionHeader("Focusgeschiedenis")

            HStack(spacing: 12) {
                NoorCard(padding: 14) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Vandaag")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(NoorTheme.inkSoft)
                        Text(NoorFormat.minutes(store.focusMinutesToday()))
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                            .foregroundStyle(NoorTheme.ink)
                    }
                }
                NoorCard(padding: 14) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Deze week")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(NoorTheme.inkSoft)
                        Text(NoorFormat.minutes(store.focusMinutesThisWeek()))
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                            .foregroundStyle(NoorTheme.ink)
                    }
                }
            }

            if sessions.isEmpty {
                EmptyStateCard(
                    icon: "timer",
                    title: "Nog geen focussessies",
                    message: "Start je eerste sessie en bouw rustig aan een scherpere dag."
                )
            } else {
                VStack(spacing: 10) {
                    ForEach(sessions) { session in
                        FocusSessionRow(session: session)
                    }
                }
            }
        }
    }
}

private struct FocusSessionRow: View {
    let session: FocusSession

    private var whenText: String {
        let calendar = Calendar.current
        let time = NoorFormat.time(session.startedAt)
        if calendar.isDateInToday(session.startedAt) {
            return "Vandaag · \(time)"
        }
        if calendar.isDateInYesterday(session.startedAt) {
            return "Gisteren · \(time)"
        }
        return "\(NoorFormat.shortDate(session.startedAt)) · \(time)"
    }

    var body: some View {
        HStack(spacing: 12) {
            IconBadge(icon: "checkmark", tint: NoorTheme.emerald, size: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(session.label)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(NoorTheme.ink)
                    .lineLimit(1)
                Text(whenText)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(NoorTheme.inkSoft)
            }
            Spacer(minLength: 6)
            Text("\(session.minutes) min")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(NoorTheme.pine)
                .padding(.vertical, 6)
                .padding(.horizontal, 10)
                .background(NoorTheme.mint)
                .clipShape(Capsule())
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 11)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: Color.black.opacity(0.035), radius: 8, x: 0, y: 3)
    }
}
