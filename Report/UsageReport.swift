import SwiftUI
import ExtensionKit
import DeviceActivity
import FamilyControls
import ManagedSettings

@main struct UsageReport: DeviceActivityReportExtension {
    var body: some DeviceActivityReportScene { UsageScene { rows in UsageRows(rows: rows) } }
}
struct UsageRow: Identifiable {
    let token: ApplicationToken
    let seconds: TimeInterval
    var id: ApplicationToken { token }
}
struct UsageScene: DeviceActivityReportScene {
    let context: DeviceActivityReport.Context = .ritim
    let content: ([UsageRow]) -> UsageRows
    func makeConfiguration(representing data: DeviceActivityResults<DeviceActivityData>) async -> [UsageRow] {
        var totals: [ApplicationToken:TimeInterval] = [:]
        for await device in data {
            for await segment in device.activitySegments {
                for await category in segment.categories {
                    for await app in category.applications {
                        if let token = app.application.token { totals[token,default: 0] += app.totalActivityDuration }
                    }
                }
            }
        }
        return totals.map { UsageRow(token: $0.key, seconds: $0.value) }.sorted { $0.seconds > $1.seconds }
    }
}
struct UsageRows: View {
    let rows: [UsageRow]
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if rows.isEmpty { Text("iOS bu dönem için kullanım verisi döndürmedi.").foregroundStyle(.secondary) }
                ForEach(rows) { row in
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            Label(row.token)
                            Spacer()
                            Text(Duration.seconds(Int(row.seconds)).formatted(.units(allowed: [.hours,.minutes,.seconds],width: .abbreviated,maximumUnitCount: 2)))
                                .monospacedDigit()
                        }
                        ProgressView(value: row.seconds,total: max(rows.first?.seconds ?? 0,1)).tint(.green)
                    }
                }
            }.frame(maxWidth: .infinity,alignment: .leading)
        }
    }
}
