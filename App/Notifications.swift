import Foundation
import UserNotifications

struct RitimError: LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}

@MainActor enum Notices {
    static let center = UNUserNotificationCenter.current()
    static func authorize() async throws {
        guard try await center.requestAuthorization(options: [.alert, .sound]) else {
            throw RitimError("Bildirim göndermek için Ayarlar’da Ritim’in bildirim iznini aç.")
        }
    }
    static func time(_ s: Any?) throws -> Int {
        let parts = (s as? String ?? "").split(separator: ":")
        guard parts.count == 2, let h = Int(parts[0]), let m = Int(parts[1]),
              (0..<24).contains(h), (0..<60).contains(m) else { throw RitimError("Geçerli bir saat seç.") }
        return 60*h+m
    }
    static func content(_ title: String, _ body: String, mode: String, minutes: Int = 0) -> UNMutableNotificationContent {
        let result = UNMutableNotificationContent()
        result.title = title
        result.body = body
        result.userInfo = ["mode": mode, "minutes": minutes]
        result.sound = .default
        return result
    }
    static func test() async throws {
        try await authorize()
        let note = content("Ritim", "Deneme bildirimin geldi.", mode: "check", minutes: 60)
        try await center.add(UNNotificationRequest(identifier: "ritim.test", content: note,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)))
    }
    static func schedule(_ p: [String: Any]) async throws -> Int {
        let start = try time(p["start"]), end = try time(p["end"]), recap = try time(p["recapTime"])
        guard let delta = p["interval"] as? Int, [30,45,60,90,120,180].contains(delta) else { throw RitimError("Aralığı kontrol et.") }
        var slots: [(Int,String)] = []
        if p["enabled"] as? Bool == true {
            guard start+delta <= end else { throw RitimError("Başlangıç ve bitiş arasına en az bir aralık sığmalı.") }
            slots = stride(from: start+delta, through: end, by: delta).map { ($0, "check") }
        }
        if p["recap"] as? Bool == true { slots.append((recap,"report")) }
        if !slots.isEmpty { try await authorize() }
        let old = await center.pendingNotificationRequests().filter { $0.identifier.hasPrefix("ritim.daily.") }
        let desired = slots.map { minute, mode -> UNNotificationRequest in
            let note = mode == "check"
                ? content("Son \(delta) dakikan nasıl geçti?", "Dokunup zamanını günlüğüne ekle.", mode: mode, minutes: delta)
                : content("Günün savaşı", "Görevlerine bak: canavarı yenmek için kaç vuruşun kaldı?", mode: mode)
            let trigger = UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: minute/60, minute: minute%60), repeats: true)
            return .init(identifier: "ritim.daily.\(mode).\(minute)", content: note, trigger: trigger)
        }
        let ids = Set(desired.map(\.identifier))
        center.removePendingNotificationRequests(withIdentifiers: old.map(\.identifier).filter { !ids.contains($0) })
        do {
            for req in desired { try await center.add(req) }
        } catch {
            center.removePendingNotificationRequests(withIdentifiers: desired.map(\.identifier))
            for req in old { try await center.add(req) }
            throw error
        }
        return desired.count
    }
}
