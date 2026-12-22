import SwiftUI

enum AppTab: String, CaseIterable, Identifiable {
    case today, planner, nutrition, money, focus

    var id: String { rawValue }

    var title: String {
        switch self {
        case .today: return "Vandaag"
        case .planner: return "Planning"
        case .nutrition: return "Voeding"
        case .money: return "Geld"
        case .focus: return "Focus"
        }
    }

    var icon: String {
        switch self {
        case .today: return "sun.max"
        case .planner: return "calendar"
        case .nutrition: return "fork.knife"
        case .money: return "creditcard"
        case .focus: return "timer"
        }
    }

    var selectedIcon: String {
        switch self {
        case .today: return "sun.max.fill"
        case .planner: return "calendar"
        case .nutrition: return "fork.knife"
        case .money: return "creditcard.fill"
        case .focus: return "timer"
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var prayerService: PrayerService
    @EnvironmentObject private var locationService: LocationService
    @EnvironmentObject private var healthService: HealthService
    @EnvironmentObject private var screenTime: ScreenTimeManager
    @EnvironmentObject private var focusTimer: FocusTimer
    @Environment(\.scenePhase) private var scenePhase

    @State private var tab: AppTab = .today
    @State private var showQuran = false
    @State private var showSettings = false

    private var prayerKey: String {
        "\(Date().dayKey)-\(store.settings.prayerMethod)-\(locationService.placeName)"
    }

    var body: some View {
        ZStack {
            switch tab {
            case .today:
                TodayView(
                    onOpenQuran: { showQuran = true },
                    onOpenSettings: { showSettings = true },
                    onOpenPlanner: { open(.planner) },
                    onOpenFocus: { open(.focus) },
                    onRefreshPrayers: { Task { await loadPrayers(force: true) } }
                )
            case .planner:
                PlannerView()
            case .nutrition:
                NutritionView()
            case .money:
                MoneyView()
            case .focus:
                FocusView(onOpenSettings: { showSettings = true })
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(NoorBackground())
        .safeAreaInset(edge: .bottom, spacing: 0) {
            BottomTabBar(selection: $tab)
                .padding(.horizontal, 16)
                .padding(.top, 6)
                .padding(.bottom, 6)
        }
        .fullScreenCover(isPresented: $showQuran) {
            QuranView()
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
        .task {
            focusTimer.connect(store: store, screenTime: screenTime)
            NotificationService.requestAuthorization()
            locationService.requestLocation()
            store.refreshDailyQuranIfNeeded()
            await healthService.refreshSteps()
            if store.gym.isBlockActive() {
                screenTime.setGymBlock(until: store.gym.socialBlockUntil)
            } else {
                screenTime.setGymBlock(until: nil)
            }
        }
        .task(id: prayerKey) {
            await loadPrayers()
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            store.refreshDailyQuranIfNeeded()
            locationService.requestLocation()
            screenTime.setGymBlock(until: store.gym.socialBlockUntil)
            Task {
                await loadPrayers(force: true)
                await healthService.refreshSteps()
            }
        }
    }

    private func open(_ newTab: AppTab) {
        withAnimation(.easeOut(duration: 0.18)) {
            tab = newTab
        }
    }

    private func loadPrayers(force: Bool = false) async {
        let coordinate = locationService.location?.coordinate
        await prayerService.load(
            latitude: coordinate?.latitude ?? 52.3676,
            longitude: coordinate?.longitude ?? 4.9041,
            place: locationService.placeName,
            method: store.settings.prayerMethod,
            force: force
        )
    }
}

struct BottomTabBar: View {
    @Binding var selection: AppTab

    var body: some View {
        HStack(spacing: 2) {
            ForEach(AppTab.allCases) { tab in
                let isSelected = selection == tab
                Button {
                    withAnimation(.easeOut(duration: 0.18)) {
                        selection = tab
                    }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: isSelected ? tab.selectedIcon : tab.icon)
                            .font(.system(size: 17, weight: isSelected ? .bold : .medium))
                            .frame(height: 21)
                        Text(tab.title)
                            .font(.system(size: 10, weight: isSelected ? .bold : .medium, design: .rounded))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .foregroundStyle(isSelected ? Color.white : NoorTheme.inkSoft)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(
                        Group {
                            if isSelected {
                                Capsule().fill(
                                    LinearGradient(
                                        colors: [NoorTheme.pine, NoorTheme.emerald],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                            }
                        }
                    )
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tab.title)
                .accessibilityAddTraits(isSelected ? [.isSelected] : [])
            }
        }
        .padding(6)
        .background(.ultraThinMaterial)
        .background(Color.white.opacity(0.72))
        .clipShape(Capsule())
        .shadow(color: Color.black.opacity(0.1), radius: 18, x: 0, y: 8)
    }
}
