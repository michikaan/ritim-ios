import DeviceActivity
import Foundation
import UserNotifications

final class ActivityMonitor: DeviceActivityMonitor {
    private static let lock = NSLock()
    override func eventDidReachThreshold(_ event: DeviceActivityEvent.Name, activity: DeviceActivityName) {
        super.eventDidReachThreshold(event, activity: activity)
        let parts = event.rawValue.split(separator: ".")
        guard activity.rawValue.hasPrefix("ritim.hour."), parts.count == 2,
              UUID(uuidString: String(parts[0])) != nil, let minutes = Int(parts[1]), (1...59).contains(minutes) else { return }
        let key = "notify." + event.rawValue
        let defaults = UserDefaults.standard
        let now = Date().timeIntervalSince1970
        Self.lock.lock()
        let last = defaults.double(forKey: key)
        if now >= last && now-last < 3600 { Self.lock.unlock(); return }
        defaults.set(now,forKey: key)
        Self.lock.unlock()
        let note = UNMutableNotificationContent()
        note.title = "Bir an dur"
        note.body = "Seçtiğin uygulamada \(minutes) dakikaya ulaştın. Kısa bir mola vermek ister misin?"
        note.sound = .default
        note.userInfo = ["mode":"screen"]
        UNUserNotificationCenter.current().add(.init(identifier: key, content: note, trigger: nil)) { error in
            guard error != nil else { return }
            Self.lock.lock()
            if defaults.double(forKey: key) == now { defaults.set(last,forKey: key) }
            Self.lock.unlock()
        }
    }
}
