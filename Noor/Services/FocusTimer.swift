import Foundation
import Combine

@MainActor
final class FocusTimer: ObservableObject {
    @Published var selectedMinutes: Int = 25
    @Published private(set) var remainingSeconds: Int = 25 * 60
    @Published private(set) var sessionTotalSeconds: Int = 25 * 60
    @Published private(set) var isRunning = false
    @Published private(set) var isPaused = false
    @Published var label: String = ""
    @Published var justCompleted = false

    private var endDate: Date?
    private var startedAt: Date?
    private var sessionMinutes = 25
    private var ticker: Task<Void, Never>?
    private weak var store: AppStore?
    private weak var screenTime: ScreenTimeManager?

    var isActive: Bool { isRunning || isPaused }

    var progress: Double {
        guard sessionTotalSeconds > 0 else { return 0 }
        return Double(sessionTotalSeconds - remainingSeconds) / Double(sessionTotalSeconds)
    }

    func connect(store: AppStore, screenTime: ScreenTimeManager) {
        self.store = store
        self.screenTime = screenTime
        if !isActive, !justCompleted {
            let preferred = store.settings.focusMinutes
            if selectedMinutes != preferred {
                select(minutes: preferred)
            }
        }
    }

    func select(minutes: Int) {
        guard !isActive else { return }
        selectedMinutes = minutes
        remainingSeconds = minutes * 60
        sessionTotalSeconds = minutes * 60
        justCompleted = false
    }

    func start() {
        guard !isRunning else { return }

        if !isPaused {
            justCompleted = false
            sessionMinutes = selectedMinutes
            sessionTotalSeconds = selectedMinutes * 60
            remainingSeconds = sessionTotalSeconds
            startedAt = Date()
        }

        isPaused = false
        isRunning = true
        let end = Date().addingTimeInterval(TimeInterval(max(1, remainingSeconds)))
        endDate = end
        screenTime?.setFocusBlock(until: end)
        NotificationService.scheduleFocusEnd(at: end)
        startTicker()
    }

    func pause() {
        guard isRunning else { return }
        tick()
        guard isRunning else { return }
        isRunning = false
        isPaused = true
        endDate = nil
        ticker?.cancel()
        ticker = nil
        screenTime?.setFocusBlock(until: nil)
        NotificationService.cancelFocusEnd()
    }

    func reset() {
        ticker?.cancel()
        ticker = nil
        isRunning = false
        isPaused = false
        endDate = nil
        remainingSeconds = selectedMinutes * 60
        sessionTotalSeconds = selectedMinutes * 60
        justCompleted = false
        screenTime?.setFocusBlock(until: nil)
        NotificationService.cancelFocusEnd()
    }

    func formatTime(_ seconds: Int) -> String {
        let clamped = max(0, seconds)
        return String(format: "%02d:%02d", clamped / 60, clamped % 60)
    }

    private func startTicker() {
        ticker?.cancel()
        ticker = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 500_000_000)
                guard let self, self.isRunning else { return }
                self.tick()
            }
        }
    }

    private func tick() {
        guard isRunning, let endDate else { return }
        let now = Date()
        if now >= endDate {
            finish()
            return
        }
        remainingSeconds = max(0, Int(endDate.timeIntervalSince(now).rounded(.up)))
    }

    private func finish() {
        ticker?.cancel()
        ticker = nil
        isRunning = false
        isPaused = false
        endDate = nil
        remainingSeconds = 0
        justCompleted = true
        screenTime?.setFocusBlock(until: nil)
        NotificationService.cancelFocusEnd()

        let trimmed = label.trimmingCharacters(in: .whitespacesAndNewlines)
        let session = FocusSession(
            startedAt: startedAt ?? Date(),
            minutes: sessionMinutes,
            label: trimmed.isEmpty ? "Focus" : trimmed,
            completed: true
        )
        store?.logFocus(session)
    }
}
