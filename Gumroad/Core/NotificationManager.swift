import Foundation
import UserNotifications

final class NotificationManager: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationManager()

    private let center = UNUserNotificationCenter.current()

    private override init() {
        super.init()
        center.delegate = self
    }

    func authorizationStatus() async -> UNAuthorizationStatus {
        await withCheckedContinuation { continuation in
            center.getNotificationSettings { settings in
                continuation.resume(returning: settings.authorizationStatus)
            }
        }
    }

    @discardableResult
    func requestAuthorization() async -> Bool {
        do {
            return try await center.requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    func schedule(alert: ScheduledAlert) {
        let date = Clock.date(fromMillis: alert.triggerTimeMillis)
        guard date.timeIntervalSinceNow > 0.5 else { return }
        let content = UNMutableNotificationContent()
        let message = SalesEngine.scheduleNotification(productName: alert.productName,
                                                       price: alert.price,
                                                       isFree: alert.isFree)
        content.title = message.title
        content.body = message.body
        content.sound = .default

        var comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        comps.timeZone = TimeZone.current
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        let request = UNNotificationRequest(identifier: identifier(for: alert.id), content: content, trigger: trigger)
        center.add(request, withCompletionHandler: nil)
    }

    func cancel(alertId: Int64) {
        center.removePendingNotificationRequests(withIdentifiers: [identifier(for: alertId)])
    }

    func cancel(alertIds: [Int64]) {
        center.removePendingNotificationRequests(withIdentifiers: alertIds.map { identifier(for: $0) })
    }

    func cancelAll() {
        center.removeAllPendingNotificationRequests()
    }

    func fireTest(productName: String, price: Double, isFree: Bool) {
        let content = UNMutableNotificationContent()
        let message = SalesEngine.scheduleNotification(productName: productName, price: price, isFree: isFree)
        content.title = message.title
        content.body = message.body
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1.0, repeats: false)
        let request = UNNotificationRequest(identifier: "test-\(UUID().uuidString)", content: content, trigger: trigger)
        center.add(request, withCompletionHandler: nil)
    }

    private func identifier(for alertId: Int64) -> String {
        "gumroad-alert-\(alertId)"
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound, .list])
    }
}
