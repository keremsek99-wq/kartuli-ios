import Foundation
import SwiftUI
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
    @MainActor
    static func reschedule(jars: [Jar], unit: TimeInterval) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: jars.map { $0.id })
        let now = Date()
        // Jars on the table come back too, for their tastings after ten days and after a month.
        let upcoming = jars
            .compactMap { jar in Cellar.due(of: jar, unit: unit).map { (jar: jar, due: $0) } }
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
            if let attachment = wakingJar() { content.attachments = [attachment] }
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: entry.due.timeIntervalSince(now), repeats: false)
            center.add(UNNotificationRequest(identifier: entry.jar.id, content: content, trigger: trigger))
        }
    }

    /// Kvi waking up, as the reminder's picture. Each request needs its own file: the system moves it away.
    @MainActor
    private static func wakingJar() -> UNNotificationAttachment? {
        let renderer = ImageRenderer(content: Kvi(mood: .wake, animated: false)
            .frame(width: 180, height: 180)
            .padding(30)
            .background(Palette.night))
        renderer.scale = 2
        guard let data = renderer.uiImage?.pngData() else { return nil }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("kvi-\(UUID().uuidString).png")
        do {
            try data.write(to: url)
            return try UNNotificationAttachment(identifier: "kvi", url: url)
        } catch {
            return nil
        }
    }
}
