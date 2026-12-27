import UserNotifications

@MainActor
protocol ReminderScheduling: AnyObject {
    /// Kullanıcı hatırlatmaya dokunup uygulamayı açtığında çağrılır.
    var onOpen: () -> Void { get set }
    /// Günde tek hatırlatma kurar. İzin verilmediyse `false` döner.
    func schedule(minute: Int) async -> Bool
    func cancel()
}

@MainActor
final class ReminderScheduler: NSObject, ReminderScheduling {
    var onOpen: () -> Void = {}
    private let identifier = "daily-orb"
    private var center: UNUserNotificationCenter { .current() }

    override init() {
        super.init()
        center.delegate = self
    }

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

extension ReminderScheduler: UNUserNotificationCenterDelegate {
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler completionHandler: @escaping () -> Void) {
        let isOpening = response.actionIdentifier == UNNotificationDefaultActionIdentifier
        DispatchQueue.main.async {
            if isOpening { MainActor.assumeIsolated { self.onOpen() } }
            completionHandler()
        }
    }
}
