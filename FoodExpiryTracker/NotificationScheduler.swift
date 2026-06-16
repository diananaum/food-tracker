import Foundation
import UserNotifications

@MainActor
final class NotificationScheduler {
    static let shared = NotificationScheduler()

    private init() {}

    func requestPermissionIfNeeded() async {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()

        guard settings.authorizationStatus == .notDetermined else {
            return
        }

        do {
            _ = try await center.requestAuthorization(options: [.alert, .badge, .sound])
        } catch {
            print("Notification permission error: \(error)")
        }
    }

    func scheduleExpiryReminder(for product: ProductItem, reminderHour: Int) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [product.notificationIdentifier])

        guard let reminderDate = Calendar.current.date(
            byAdding: .day,
            value: -product.reminderDaysBefore,
            to: product.expiryDate
        ) else {
            return
        }

        let startOfReminderDay = Calendar.current.startOfDay(for: reminderDate)
        let reminderComponents = DateComponents(hour: reminderHour)
        let reminderTime = Calendar.current.date(
            byAdding: reminderComponents,
            to: startOfReminderDay
        ) ?? reminderDate

        guard reminderTime > .now else {
            return
        }

        let content = UNMutableNotificationContent()
        content.title = "Срок годности подходит"
        content.body = "\(product.name) лучше использовать до \(product.expiryDate.formatted(date: .abbreviated, time: .omitted))."
        content.sound = .default

        let triggerComponents = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute],
            from: reminderTime
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: triggerComponents, repeats: false)
        let request = UNNotificationRequest(
            identifier: product.notificationIdentifier,
            content: content,
            trigger: trigger
        )

        center.add(request) { error in
            if let error {
                print("Notification scheduling error: \(error)")
            }
        }
    }

    func removeReminder(for product: ProductItem) {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [product.notificationIdentifier])
    }
}
