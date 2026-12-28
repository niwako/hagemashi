import Foundation
import Observation
import UserNotifications

/// Three daily notifications that ask how the user is feeling, or if they want to add something
/// to their collection. They're scheduled on the device, so nothing is sent to a server.
@Observable
final class CheckIns: NSObject, UNUserNotificationCenterDelegate {
    enum Destination {
        case feelings, newEntry
    }

    struct CheckIn: Identifiable {
        /// Stays the same if the time changes, so an app update replaces the old check-in.
        let id: String
        let hour: Int
        let minute: Int
        let title: String
        let body: String

        var timeOfDay: DateComponents { DateComponents(hour: hour, minute: minute) }
    }

    // These can appear on a locked screen, so they never mention anything the user has written.
    static let daily = [
        CheckIn(
            id: "morning", hour: 8, minute: 30,
            title: "Good morning. How are you feeling?",
            body: "Take a moment to check in, or add something to My Collection."
        ),
        CheckIn(
            id: "afternoon", hour: 13, minute: 30,
            title: "How are you feeling this afternoon?",
            body: "Check in, or add something good from today to My Collection."
        ),
        CheckIn(
            id: "evening", hour: 21, minute: 30,
            title: "How are you feeling tonight?",
            body: "Check in, or save something from today to My Collection."
        ),
    ]

    private static let enabledKey = "checkInsEnabled"
    private static let categoryID = "check-in"
    private static let addActionID = "add-entry"

    private(set) var isEnabled = UserDefaults.standard.bool(forKey: enabledKey)
    /// Whether notifications are turned off for the app in iOS Settings.
    private(set) var isBlocked = false
    /// Where a tapped notification should lead. Cleared once the app has gone there.
    var destination: Destination?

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
        center.removeAllPendingNotificationRequests()
    }

    /// Picks up changes made in iOS Settings, and to the check-ins in an app update.
    func refresh() async {
        isBlocked = await center.notificationSettings().authorizationStatus == .denied
        if isEnabled { await schedule() }
    }

    private func setEnabled(_ enabled: Bool) {
        isEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: Self.enabledKey)
    }

    private func schedule() async {
        for checkIn in Self.daily {
            let content = UNMutableNotificationContent()
            content.title = checkIn.title
            content.body = checkIn.body
            content.sound = .default
            content.categoryIdentifier = Self.categoryID
            // Adding a request replaces any earlier one with the same identifier.
            try? await center.add(UNNotificationRequest(
                identifier: checkIn.id,
                content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: checkIn.timeOfDay, repeats: true)
            ))
        }
        // Turned off while scheduling.
        if !isEnabled { turnOff() }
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
