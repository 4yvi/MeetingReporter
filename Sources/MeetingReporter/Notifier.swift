import UserNotifications

/// Local notifications: "call detected, start recording?" and "call ended, stop?".
final class Notifier: NSObject, UNUserNotificationCenterDelegate {
    static let startAction = "start"
    static let stopAction = "stop"
    private static let startCategory = "call-start"
    private static let stopCategory = "call-end"

    var onStart: (() -> Void)?
    var onStop: (() -> Void)?

    func setUp() {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        let start = UNNotificationAction(identifier: Self.startAction, title: L10n.startRecording, options: [.foreground])
        let stop = UNNotificationAction(identifier: Self.stopAction, title: L10n.stopRecording, options: [])
        center.setNotificationCategories([
            UNNotificationCategory(identifier: Self.startCategory, actions: [start], intentIdentifiers: []),
            UNNotificationCategory(identifier: Self.stopCategory, actions: [stop], intentIdentifiers: [])
        ])
        center.requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    func offerRecording() { post(title: L10n.callDetected, body: L10n.callDetectedBody, category: Self.startCategory) }
    func offerStop() { post(title: L10n.callEnded, body: L10n.callEndedBody, category: Self.stopCategory) }

    private func post(title: String, body: String, category: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.categoryIdentifier = category
        content.sound = .default
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        switch response.actionIdentifier {
        case Self.startAction: onStart?()
        case Self.stopAction: onStop?()
        default: break
        }
        completionHandler()
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }
}
