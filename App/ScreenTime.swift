// Ritim Lite derlemesinde (RITIM_LITE) Ekran Süresi kodu derlenmez.
#if !RITIM_LITE
import SwiftUI
import DeviceActivity
import FamilyControls
import ManagedSettings

struct UsageRule: Identifiable, Codable {
    var id = UUID()
    let token: ApplicationToken
    var minutes = 5
}

struct RuleConfig: Codable {
    var apps: [UsageRule] = []
    var enabled = false
}

@MainActor final class RuleStore: ObservableObject {
    @Published private(set) var config = RuleConfig()
    private let center = DeviceActivityCenter()
    private let key = "ritim.screen.v1"
    private let offsets = Array(stride(from: 0, to: 60, by: 5))
    init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let saved = try? JSONDecoder().decode(RuleConfig.self, from: data) { config = saved }
    }
    private func names(_ offset: Int) -> DeviceActivityName { .init("ritim.hour.\(offset)") }
    private func install(_ next: RuleConfig) throws {
        if !next.enabled {
            center.stopMonitoring(offsets.map(names))
            return
        }
        var events: [DeviceActivityEvent.Name: DeviceActivityEvent] = [:]
        for app in next.apps {
            let name = DeviceActivityEvent.Name("\(app.id.uuidString).\(app.minutes)")
            events[name] = DeviceActivityEvent(applications: [app.token], threshold: DateComponents(minute: app.minutes),
                                               includesPastActivity: false)
        }
        for offset in offsets {
            // Omitting the hour makes each pair recur hourly in local civil time.
            let schedule = DeviceActivitySchedule(intervalStart: DateComponents(minute: offset, second: 0),
                intervalEnd: DateComponents(minute: (offset+59)%60, second: 59), repeats: true)
            guard let interval = schedule.nextInterval, abs(interval.duration-3599) < 2 else {
                throw RitimError("iOS bu saatlik izleme aralığını oluşturamadı.")
            }
            try center.startMonitoring(names(offset), during: schedule, events: events)
        }
    }
    func save(_ draft: RuleConfig) async throws {
        let next = RuleConfig(apps: draft.apps, enabled: draft.enabled && !draft.apps.isEmpty)
        if next.enabled {
            guard AuthorizationCenter.shared.authorizationStatus == .approved else { throw RitimError("Ekran Süresi iznini aç.") }
            try await Notices.authorize()
        }
        let encoded = try JSONEncoder().encode(next)
        do { try install(next) }
        catch {
            let failure = error.localizedDescription
            do { try install(config) }
            catch {
                center.stopMonitoring(offsets.map(names))
                config.enabled = false
                UserDefaults.standard.set(try JSONEncoder().encode(config), forKey: key)
                throw RitimError("iOS izlemeyi başlatamadı. Seçimlerin saklandı. Uyarıları yeniden açabilirsin. " + failure)
            }
            throw RitimError("İzleme ayarı uygulanamadı. " + failure)
        }
        UserDefaults.standard.set(encoded, forKey: key)
        config = next
    }
}

struct RuleEditor: View {
    @ObservedObject var store: RuleStore
    @ObservedObject private var auth = AuthorizationCenter.shared
    @Environment(\.dismiss) private var dismiss
    @State private var draft = RuleConfig()
    @State private var picked = FamilyActivitySelection()
    @State private var picker = false
    @State private var busy = false
    @State private var loaded = false
    @State private var message = ""
    var body: some View {
        Form {
            if auth.authorizationStatus != .approved {
                Section {
                    Button("Ekran Süresi erişimine izin ver") {
                        Task {
                            do { try await auth.requestAuthorization(for: .individual); message = "" }
                            catch { message = error.localizedDescription }
                        }
                    }
                } footer: { Text("iPhone bu izni kendi kullanımını ölçmek ve raporlamak için ister.") }
            }
            Section {
                Button("Uygulamaları seç") {
                    var current = FamilyActivitySelection()
                    current.applicationTokens = Set(draft.apps.map(\.token))
                    picked = current
                    picker = true
                }.disabled(auth.authorizationStatus != .approved)
                ForEach($draft.apps) { $app in
                    VStack(alignment: .leading, spacing: 8) {
                        Label(app.token)
                        Stepper("Uyarı eşiği · \(app.minutes) dk", value: $app.minutes, in: 1...59)
                            .font(.subheadline)
                    }
                }
                if !draft.apps.isEmpty { Toggle("Süre uyarılarını aç", isOn: $draft.enabled) }
            } header: { Text("Seçili uygulamalar") } footer: {
                Text("Her uygulamanın süresi ayrı toplanır. Her 5 dakikada başlayan bir saatlik aralıklar izlenir. Aralık sınırına denk gelen kullanımlar gözden kaçabilir. Aynı eşik için saatte en fazla bir bildirim gönderilir.")
            }
            if !message.isEmpty { Text(message) }
            Button(busy ? "Kaydediliyor…" : "Seçimi kaydet") {
                busy = true
                Task {
                    defer { busy = false }
                    do { try await store.save(draft); dismiss() } catch { message = error.localizedDescription }
                }
            }
        }
        .navigationTitle("Ekran süresi")
        .onAppear {
            if !loaded { draft = store.config; loaded = true }
        }
        .disabled(busy).interactiveDismissDisabled(busy)
        .familyActivityPicker(isPresented: $picker, selection: $picked)
        .onChange(of: picked) { _, selection in
            let wasEmpty = draft.apps.isEmpty
            draft.apps.removeAll { !selection.applicationTokens.contains($0.token) }
            for token in selection.applicationTokens where !draft.apps.contains(where: { $0.token == token }) {
                draft.apps.append(UsageRule(token: token))
            }
            if wasEmpty && !draft.apps.isEmpty { draft.enabled = true }
            if draft.apps.isEmpty { draft.enabled = false }
            message = selection.categoryTokens.isEmpty && selection.webDomainTokens.isEmpty ? "" : "Kategori içinden uygulamaları tek tek seç. Seçiminde yalnızca uygulamalar kaydedilir."
        }
    }
}

struct ScreenReport: View {
    @ObservedObject var store: RuleStore
    let period: DateInterval
    @ObservedObject private var auth = AuthorizationCenter.shared
    @State private var settings = false
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(period.start.formatted(date: .abbreviated,time: .omitted) + " – " +
                 period.end.addingTimeInterval(-1).formatted(date: .abbreviated,time: .omitted))
                .font(.subheadline).foregroundStyle(.secondary)
            if auth.authorizationStatus == .approved && !store.config.apps.isEmpty {
                DeviceActivityReport(.ritim, filter: DeviceActivityFilter(segment: .daily(during: period),
                    users: .all, devices: .init([.iPhone]), applications: Set(store.config.apps.map(\.token))))
            } else {
                Text("Kullanım raporu için Ekran Süresi erişimini açıp uygulamalarını seç.")
                Button("Uygulama seçimine git") { settings = true }
            }
        }
        .frame(maxWidth: .infinity,maxHeight: .infinity,alignment: .topLeading).padding()
        .navigationTitle("Uygulama kullanımı")
        .navigationDestination(isPresented: $settings) { RuleEditor(store: store) }
    }
}
#endif
