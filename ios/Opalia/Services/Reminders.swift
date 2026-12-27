import UserNotifications

protocol ReminderScheduling {
    /// Günde tek hatırlatma kurar. İzin verilmediyse `false` döner.
    func schedule(minute: Int) async -> Bool
    func cancel()
}

struct ReminderScheduler: ReminderScheduling {
    private let identifier = "daily-orb"
    private var center: UNUserNotificationCenter { .current() }

    func schedule(minute: Int) async -> Bool {
        guard (try? await center.requestAuthorization(options: [.alert, .sound])) == true else { return false }
        let content = UNMutableNotificationContent()
        content.title = String(localized: "Bugün nasıl hissettin?")
        content.body = String(localized: "Küren seni bekliyor.")
        content.sound = .default
        let trigger = UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: minute / 60, minute: minute % 60), repeats: true)
        do {
            try await center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
            return true
        } catch {
            return false
        }
    }

    func cancel() { center.removePendingNotificationRequests(withIdentifiers: [identifier]) }
}
