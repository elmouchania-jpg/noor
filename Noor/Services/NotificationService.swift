import Foundation
import UserNotifications

enum NotificationService {
    private static let gymBlockEndID = "noor.gym.block.end"
    private static let focusEndID = "noor.focus.end"

    static func requestAuthorization() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    static func scheduleGymBlockEnd(at date: Date) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [gymBlockEndID])
        let seconds = date.timeIntervalSinceNow
        guard seconds > 1 else { return }

        let content = UNMutableNotificationContent()
        content.title = "Gym-blokkade afgelopen"
        content.body = "Het is 23:59. Open Noor om je sociale media weer vrij te geven."
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
        let request = UNNotificationRequest(identifier: gymBlockEndID, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    static func cancelGymBlockEnd() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [gymBlockEndID])
    }

    static func scheduleFocusEnd(at date: Date) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [focusEndID])
        let seconds = date.timeIntervalSinceNow
        guard seconds > 1 else { return }

        let content = UNMutableNotificationContent()
        content.title = "Focus afgerond"
        content.body = "Je focussessie is klaar. Neem een korte pauze."
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
        let request = UNNotificationRequest(identifier: focusEndID, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    static func cancelFocusEnd() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [focusEndID])
    }
}
