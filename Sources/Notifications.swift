import Foundation
import UserNotifications

/// macOS notifications for device switches. Each kind can be turned off in Settings.
final class Notifier {
    static let shared = Notifier()
    private var authorized: Bool?

    enum Kind: String { case switched }

    func enabled(_ kind: Kind) -> Bool {
        UserDefaults.standard.object(forKey: "notify." + kind.rawValue) as? Bool ?? true
    }

    func post(_ kind: Kind, title: String, body: String, id: String? = nil) {
        guard enabled(kind) else { return }
        // UNUserNotificationCenter needs a real app bundle; the --cli tools run without one.
        guard Bundle.main.bundleIdentifier != nil else { return }
        let center = UNUserNotificationCenter.current()
        let send = {
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body
            center.add(UNNotificationRequest(identifier: id ?? UUID().uuidString, content: content, trigger: nil))
        }
        if authorized == true { send(); return }
        center.requestAuthorization(options: [.alert, .sound]) { [weak self] granted, _ in
            self?.authorized = granted
            if granted { send() }
        }
    }
}
