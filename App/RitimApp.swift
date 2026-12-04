import SwiftUI
import UserNotifications

struct Notice: Identifiable {
    let id = UUID()
    let mode: String
    let end: Date
    let minutes: Int
}

@MainActor final class Inbox: ObservableObject {
    static let shared = Inbox()
    @Published var notice: Notice?
}

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent note: UNNotification,
                                withCompletionHandler finish: @escaping (UNNotificationPresentationOptions) -> Void) {
        finish([.banner, .list, .sound])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler finish: @escaping () -> Void) {
        let item = response.notification
        let data = item.request.content.userInfo
        let notice = Notice(mode: data["mode"] as? String ?? "check", end: item.date, minutes: data["minutes"] as? Int ?? 60)
        Task { @MainActor in
            Inbox.shared.notice = notice
            finish()
        }
    }
}

enum Panel: Identifiable {
    case rules, report(DateInterval)
    var id: String {
        switch self {
        case .rules: return "rules"
        case .report(let period): return "report-\(period.start.timeIntervalSince1970)"
        }
    }
}

@main struct RitimApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    var body: some Scene { WindowGroup { RitimHome() } }
}

struct RitimHome: View {
    #if !RITIM_LITE
    @StateObject private var rules = RuleStore()
    #endif
    @ObservedObject private var inbox = Inbox.shared
    @State private var panel: Panel?
    var body: some View {
        JournalView(panel: $panel, inbox: inbox)
            .background(Color(red: 0.98, green: 0.976, blue: 0.96))
            .sheet(item: $panel) { current in
                NavigationStack {
                    panelContent(current)
                        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Kapat") { panel = nil } } }
                }
                .tint(Color(red: 0.14, green: 0.35, blue: 0.26))
            }
    }

    @ViewBuilder private func panelContent(_ current: Panel) -> some View {
        #if RITIM_LITE
        Text("Ekran Süresi bu sürümde yer almıyor.")
            .padding()
        #else
        switch current {
        case .rules: RuleEditor(store: rules)
        case .report(let period): ScreenReport(store: rules, period: period)
        }
        #endif
    }
}
