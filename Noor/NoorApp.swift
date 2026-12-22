import SwiftUI

@main
@MainActor
struct NoorApp: App {
    @StateObject private var store = AppStore()
    @StateObject private var prayerService = PrayerService()
    @StateObject private var locationService = LocationService()
    @StateObject private var quranService = QuranService()
    @StateObject private var healthService = HealthService()
    @StateObject private var screenTime = ScreenTimeManager()
    @StateObject private var focusTimer = FocusTimer()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(prayerService)
                .environmentObject(locationService)
                .environmentObject(quranService)
                .environmentObject(healthService)
                .environmentObject(screenTime)
                .environmentObject(focusTimer)
                .tint(NoorTheme.pine)
                .preferredColorScheme(.light)
        }
    }
}
