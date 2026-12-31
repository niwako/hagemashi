import Foundation
import Observation
import UserNotifications

/// Daily notifications, at times the user chooses, that ask how the user is feeling, or if they want to add something
/// to their collection. They're scheduled on the device, so nothing is sent to a server.
@Observable
final class CheckIns: NSObject, UNUserNotificationCenterDelegate {
    enum Destination {
        case feelings, newEntry
    }

    /// A time of day to check in.
    struct Time: Identifiable, Codable, Equatable {
        var id = UUID()
        var hour: Int
        var minute: Int

        var partOfDay: PartOfDay {
            switch hour {
            case 5..<12: .morning
            case 12..<17: .afternoon
            default: .evening
            }
        }
    }

    enum PartOfDay {
        case morning, afternoon, evening
    }

    static let maximumCount = 10
    private static let defaultTimes = [
        Time(hour: 8, minute: 30), Time(hour: 13, minute: 30), Time(hour: 21, minute: 30),
    ]

    private static let timesKey = "checkInTimes"
    private static let enabledKey = "checkInsEnabled"
    private static let categoryID = "check-in"
    private static let addActionID = "add-entry"

    /// When to check in. Changes are saved and scheduled right away.
    var times = savedTimes() {
        didSet {
            guard times != oldValue else { return }
            UserDefaults.standard.set(try? JSONEncoder().encode(times), forKey: Self.timesKey)
            if isEnabled { Task { await schedule() } }
        }
    }
    private(set) var isEnabled = UserDefaults.standard.bool(forKey: enabledKey)
    /// Whether notifications are turned off for the app in iOS Settings.
    private(set) var isBlocked = false
    /// Where a tapped notification should lead. Cleared once the app has gone there.
    var destination: Destination?

    /// Counts schedule changes, so an older one that's still running can stop.
    @ObservationIgnored private var scheduleID = 0
    @ObservationIgnored private let center = UNUserNotificationCenter.current()

    override init() {
        super.init()
        center.delegate = self
        let add = UNNotificationAction(
            identifier: Self.addActionID,
            title: String(localized: "Add to My Collection"),
            options: .foreground
        )
        center.setNotificationCategories([
            UNNotificationCategory(identifier: Self.categoryID, actions: [add], intentIdentifiers: [])
        ])
    }

    /// Asks for permission if needed, then schedules the check-ins.
    func turnOn() async {
        let isAllowed = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        isBlocked = !isAllowed
        setEnabled(isAllowed)
        if isAllowed { await schedule() }
    }

    func turnOff() {
        setEnabled(false)
        scheduleID += 1
        center.removeAllPendingNotificationRequests()
    }

    /// Picks up changes made in iOS Settings, and to the check-ins in an app update.
    func refresh() async {
        isBlocked = await center.notificationSettings().authorizationStatus == .denied
        if isEnabled { await schedule() }
    }

    /// Adds a check-in at a time that isn't taken yet.
    func addTime() {
        let hours = [12, 18, 10, 15, 20, 7, 9, 11, 16, 22]
        guard times.count < Self.maximumCount,
              let hour = hours.first(where: { hour in
                  !times.contains { $0.hour == hour && $0.minute == 0 }
              })
        else { return }
        times.append(Time(hour: hour, minute: 0))
    }

    /// Kept separate from editing, so a time doesn't move while the user is changing it.
    func sortTimes() {
        times = Self.sorted(times)
    }

    private static func savedTimes() -> [Time] {
        guard let data = UserDefaults.standard.data(forKey: timesKey),
              let times = try? JSONDecoder().decode([Time].self, from: data),
              !times.isEmpty
        else { return defaultTimes }
        return sorted(times)
    }

    private static func sorted(_ times: [Time]) -> [Time] {
        times.sorted { ($0.hour, $0.minute) < ($1.hour, $1.minute) }
    }

    private func setEnabled(_ enabled: Bool) {
        isEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: Self.enabledKey)
    }

    private func schedule() async {
        scheduleID += 1
        let id = scheduleID

        // Named by time, so choosing the same time twice still sends one notification.
        var requests: [String: UNNotificationRequest] = [:]
        for time in times {
            let name = "check-in-\(time.hour)-\(time.minute)"
            requests[name] = UNNotificationRequest(
                identifier: name,
                content: content(for: time.partOfDay),
                trigger: UNCalendarNotificationTrigger(
                    dateMatching: DateComponents(hour: time.hour, minute: time.minute),
                    repeats: true
                )
            )
        }

        let pending = await center.pendingNotificationRequests().map(\.identifier)
        guard id == scheduleID else { return }
        center.removePendingNotificationRequests(
            withIdentifiers: pending.filter { requests[$0] == nil }
        )
        for request in requests.values {
            try? await center.add(request)
            // The times changed, or check-ins were turned off, while this was running.
            guard id == scheduleID else {
                if !isEnabled { center.removeAllPendingNotificationRequests() }
                return
            }
        }
    }

    /// These can appear on a locked screen, so they never mention anything the user has written.
    private func content(for partOfDay: PartOfDay) -> UNNotificationContent {
        let content = UNMutableNotificationContent()
        switch partOfDay {
        case .morning:
            content.title = "Good morning. How are you feeling?"
            content.body = "Take a moment to check in, or add something to My Collection."
        case .afternoon:
            content.title = "How are you feeling this afternoon?"
            content.body = "Check in, or add something good from today to My Collection."
        case .evening:
            content.title = "How are you feeling tonight?"
            content.body = "Check in, or save something from today to My Collection."
        }
        content.sound = .default
        content.categoryIdentifier = Self.categoryID
        return content
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        switch response.actionIdentifier {
        case Self.addActionID: destination = .newEntry
        case UNNotificationDefaultActionIdentifier: destination = .feelings
        default: break
        }
        completionHandler()
    }
}
