// CareReminders.swift
// Local notifications for watering (Account > Care reminders, Figma 510:4788 / 518:4857).
// One notification per plant on its next watering day, at the time the user picked.
// Everything stays on the phone: UNUserNotificationCenter, no server.
import Foundation
import UserNotifications

enum CareReminders {
    /// Settings keys, shared with the Account screen.
    static let enabledKey = "careRemindersOn"
    static let minutesKey = "careReminderMinutes"   // minutes after midnight
    static let defaultMinutes = 8 * 60              // 8:00 in the morning
    private static let idPrefix = "kyari.water."
    /// iOS keeps at most 64 pending notifications per app.
    private static let maxPending = 60

    /// Ask once for permission. Returns true if notifications are allowed.
    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    /// Replace all Kyari watering notifications with one per plant on its next watering day.
    /// A plant that is already due gets today's reminder if that time is still ahead, else tomorrow's.
    static func reschedule(plants: [GardenPlant], enabled: Bool, minutes: Int, now: Date = .now,
                           calendar: Calendar = .current) async {
        let center = UNUserNotificationCenter.current()
        let ours = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(idPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: ours)
        guard enabled else { return }

        let reminders: [(GardenPlant, Date)] = plants.compactMap { plant in
            guard let due = plant.nextWatering(calendar: calendar) else { return nil }
            var fire = calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0,
                                     of: max(calendar.startOfDay(for: due), calendar.startOfDay(for: now)))!
            if fire <= now { fire = calendar.date(byAdding: .day, value: 1, to: fire)! }
            return (plant, fire)
        }
        for (plant, fire) in reminders.sorted(by: { $0.1 < $1.1 }).prefix(maxPending) {
            let content = UNMutableNotificationContent()
            content.title = "Time to water \(plant.name)"
            content.body = [plant.space, plant.waterEveryDays.map { "every \($0) days" }]
                .compactMap { $0 }.joined(separator: " · ")
            content.sound = .default
            let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
            let request = UNNotificationRequest(identifier: idPrefix + plant.id, content: content,
                                                trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false))
            try? await center.add(request)
        }
    }
}
