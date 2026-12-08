import Foundation
import UserNotifications
import KartuliKit

/// Local reminders for jars that have finished resting. No streak pressure: one message when something is ready.
enum JarNotifications {
    static func status() async -> UNAuthorizationStatus {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
    }

    static func request() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    /// Replaces every pending reminder. Jars that come due close together share one message.
    static func reschedule(jars: [Jar], unit: TimeInterval) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: jars.map { $0.id })
        let now = Date()
        let upcoming = jars
            .filter { !$0.served }
            .map { (jar: $0, due: $0.sealedAt.addingTimeInterval(Double($0.restDays) * unit)) }
            .filter { $0.due.timeIntervalSince(now) > 1 }
            .sorted { $0.due < $1.due }
        var lastScheduled: Date?
        for entry in upcoming {
            if let last = lastScheduled, entry.due.timeIntervalSince(last) < unit * 0.8 { continue }
            lastScheduled = entry.due
            let content = UNMutableNotificationContent()
            content.title = String(localized: "Time to review")
            content.body = String(localized: "Words from \(entry.jar.label) are ready. Can you still say them? It takes a minute.")
            content.sound = .default
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: entry.due.timeIntervalSince(now), repeats: false)
            center.add(UNNotificationRequest(identifier: entry.jar.id, content: content, trigger: trigger))
        }
    }
}
