import Foundation
import Combine

#if SCREEN_TIME_ENABLED
import FamilyControls
import ManagedSettings
#endif

/// Shields the apps the user picked in the system Screen Time picker.
/// This needs Apple's Family Controls entitlement and the `SCREEN_TIME_ENABLED`
/// compile flag. Without that flag it stays inactive and the app still builds.
@MainActor
final class ScreenTimeManager: ObservableObject {
    static let isSupported: Bool = {
        #if SCREEN_TIME_ENABLED
        return true
        #else
        return false
        #endif
    }()

    @Published var isAuthorized = false
    @Published var isShielding = false
    @Published var hasSelection = false
    @Published var isPickerPresented = false
    @Published var lastError: String?

    private var focusUntil: Date?
    private var gymUntil: Date?
    private let selectionKey = "noor.screenTime.selection"

#if SCREEN_TIME_ENABLED
    @Published var selection = FamilyActivitySelection() {
        didSet {
            persistSelection()
            hasSelection = Self.hasItems(selection)
            refreshShield()
        }
    }

    private let store = ManagedSettingsStore(named: ManagedSettingsStore.Name("noor.social.block"))

    init() {
        if let data = UserDefaults.standard.data(forKey: selectionKey),
           let decoded = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) {
            selection = decoded
        }
        hasSelection = Self.hasItems(selection)
        isAuthorized = AuthorizationCenter.shared.authorizationStatus == .approved
    }

    static func hasItems(_ value: FamilyActivitySelection) -> Bool {
        !value.applicationTokens.isEmpty || !value.categoryTokens.isEmpty || !value.webDomainTokens.isEmpty
    }

    func prepareToChooseApps() async {
        if !isAuthorized {
            await requestAuthorization()
        }
        if isAuthorized {
            isPickerPresented = true
        }
    }

    func requestAuthorization() async {
        guard !isAuthorized else { return }
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            isAuthorized = true
            lastError = nil
            refreshShield()
        } catch {
            isAuthorized = false
            lastError = "Schermtijd-toestemming is niet verleend. Je kunt sociale media dan niet automatisch blokkeren."
        }
    }

    func setFocusBlock(until date: Date?) {
        focusUntil = date
        refreshShield()
    }

    func setGymBlock(until date: Date?) {
        gymUntil = date
        refreshShield()
    }

    func clearAllBlocks() {
        focusUntil = nil
        gymUntil = nil
        refreshShield()
    }

    private func refreshShield() {
        let now = Date()
        let focusActive = (focusUntil ?? .distantPast) > now
        let gymActive = (gymUntil ?? .distantPast) > now
        let shouldShield = (focusActive || gymActive) && isAuthorized && hasSelection

        if shouldShield {
            store.shield.applications = selection.applicationTokens.isEmpty ? nil : selection.applicationTokens
            store.shield.applicationCategories = selection.categoryTokens.isEmpty ? nil : .specific(selection.categoryTokens)
            store.shield.webDomains = selection.webDomainTokens.isEmpty ? nil : selection.webDomainTokens
            isShielding = true
        } else {
            store.shield.applications = nil
            store.shield.applicationCategories = nil
            store.shield.webDomains = nil
            isShielding = false
        }
    }

    private func persistSelection() {
        if let data = try? JSONEncoder().encode(selection) {
            UserDefaults.standard.set(data, forKey: selectionKey)
        }
    }

#else
    func prepareToChooseApps() async {}
    func requestAuthorization() async {}
    func setFocusBlock(until date: Date?) {}
    func setGymBlock(until date: Date?) {}
    func clearAllBlocks() {}
#endif
}
