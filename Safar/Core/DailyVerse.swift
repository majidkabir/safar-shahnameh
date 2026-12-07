import Foundation
import UserNotifications

/// "بیت روز": a morning notification with the verse of the day.
enum DailyVerse {
    static let hour = 8
    private static let prefix = "verse."

    static var isOn: Bool {
        get { UserDefaults.standard.bool(forKey: "verse.notify") }
        set { UserDefaults.standard.set(newValue, forKey: "verse.notify") }
    }

    /// Asks for permission the first time; returns whether reminders are now on.
    static func enable() async -> Bool {
        let granted = (try? await UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound])) ?? false
        isOn = granted
        if granted { await schedule() }
        return granted
    }

    static func disable() {
        isOn = false
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: (0..<30).map { "\(prefix)\($0)" })
    }

    /// Notifications can't change text by themselves, so the next 30 mornings are scheduled
    /// ahead each time the app opens.
    @MainActor
    static func schedule() async {
        guard isOn else { return }
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: (0..<30).map { "\(prefix)\($0)" })
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        for offset in 0..<30 {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today),
                  let fire = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day),
                  fire > .now,
                  // The verse for the moment the notification fires (Tehran day), same as the Telegram post.
                  let verse = Catalog.shared.verseOfDay(fire) else { continue }
            let content = UNMutableNotificationContent()
            content.title = "بیت روز"
            content.body = "\(verse.first)\n\(verse.second)"
            content.sound = .default
            let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: "\(prefix)\(offset)", content: content, trigger: trigger))
        }
    }
}
