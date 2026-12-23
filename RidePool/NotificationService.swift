// NotificationService.swift – RidePool
// Wraps UNUserNotifications for local push notifications.
// All ride lifecycle events (request received, accepted, declined) fire a
// local notification so the user sees an alert even when the app is in the background.
//
// Production note: replace local scheduling with Firebase Cloud Messaging
// (FCM) to reach users when the app is not running. FCM requires a server-side
// component (Cloud Function) and an APNs auth key uploaded to Firebase Console.

import Foundation
import UserNotifications

@MainActor
final class NotificationService {

    static let shared = NotificationService()
    private init() {}

    // MARK: - Permission

    func requestPermission() async {
        let center = UNUserNotificationCenter.current()
        _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
    }

    // MARK: - Ride Request Received (shown to driver)

    func notifyRideRequestReceived(from riderName: String, eventName: String) {
        schedule(
            id: "req-\(UUID().uuidString)",
            title: "New ride request",
            body: "\(riderName) wants a seat for \(eventName).",
            sound: .default,
            delay: 0.5
        )
    }

    // MARK: - Request Accepted (shown to rider)

    func notifyRequestAccepted(eventName: String) {
        schedule(
            id: "acc-\(UUID().uuidString)",
            title: "Ride confirmed!",
            body: "You have a seat for \(eventName).",
            sound: .default,
            delay: 0.5
        )
    }

    // MARK: - Request Declined (shown to rider)

    func notifyRequestDeclined(for eventName: String) {
        schedule(
            id: "dec-\(UUID().uuidString)",
            title: "Ride unavailable",
            body: "Your ride request for \(eventName) was declined. Check for other offers.",
            sound: .default,
            delay: 0.5
        )
    }

    // MARK: - Event reminders

    /// Schedules one reminder per event and removes any for events not in the list.
    func syncEventReminders(for events: [RPEvent]) {
        let prefix = "reminder-"
        let wanted = Set(events.map { prefix + $0.id })
        Task {
            let center = UNUserNotificationCenter.current()
            let stale = await center.pendingNotificationRequests().map(\.identifier)
                .filter { $0.hasPrefix(prefix) && !wanted.contains($0) }
            center.removePendingNotificationRequests(withIdentifiers: stale)
        }
        for event in events {
            guard let date = Self.reminderDate(for: event.date) else { continue }
            let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
            // Same identifier replaces the previous reminder, so a moved event is updated.
            schedule(
                id: prefix + event.id,
                title: "Your ride is coming up",
                body: "\(event.name) is on \(event.date.formatted(date: .abbreviated, time: .shortened)).",
                sound: .default,
                trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            )
        }
    }

    /// 9 AM the day before, or two hours before if that has already passed.
    static func reminderDate(for eventDate: Date, now: Date = Date()) -> Date? {
        let calendar = Calendar.current
        let dayBefore = calendar.date(byAdding: .day, value: -1, to: eventDate)
            .flatMap { calendar.date(bySettingHour: 9, minute: 0, second: 0, of: $0) }
        return [dayBefore, eventDate.addingTimeInterval(-2 * 3600)].compactMap { $0 }.first { $0 > now }
    }

    // MARK: - Private

    private func schedule(
        id: String,
        title: String,
        body: String,
        sound: UNNotificationSound,
        delay: TimeInterval = 1,
        trigger: UNNotificationTrigger? = nil
    ) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body  = body
        content.sound = sound

        let notifTrigger = trigger ?? UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: notifTrigger)

        UNUserNotificationCenter.current().add(request) { error in
            if let error { print("NotificationService error: \(error)") }
        }
    }
}
