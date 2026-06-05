import SwiftUI
import ServiceManagement

struct SettingsView: View {
    @ObservedObject var config: AppConfig
    @State private var launchAtLogin = (SMAppService.mainApp.status == .enabled)

    var body: some View {
        Form {
            Section("General") {
                Toggle("Enable blocking", isOn: $config.enabled)
                Toggle("Launch at login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, newValue in
                        setLaunchAtLogin(newValue)
                    }
            }

            Section("Daily window (Asia/Kolkata · IST)") {
                MinutePicker(title: "Start", minutes: $config.windowStartMinutes)
                MinutePicker(title: "End", minutes: $config.windowEndMinutes)
            }

            Section("Limit") {
                Stepper(value: $config.limitMinutes, in: 1...600) {
                    Text("Block after \(config.limitMinutes) min of watching")
                }
            }

            Section {
                Text("Tip: for quick testing, set the window to span now and the limit to 1 minute.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .padding(20)
        .frame(width: 420)
    }

    private func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled { try SMAppService.mainApp.register() }
            else { try SMAppService.mainApp.unregister() }
        } catch {
            // Revert the toggle if the system rejected the change.
            launchAtLogin = (SMAppService.mainApp.status == .enabled)
        }
    }
}

/// Hour + minute pickers bound to a minutes-of-day Int.
private struct MinutePicker: View {
    let title: String
    @Binding var minutes: Int

    private var hour: Binding<Int> {
        Binding(get: { minutes / 60 }, set: { minutes = $0 * 60 + (minutes % 60) })
    }
    private var minute: Binding<Int> {
        Binding(get: { minutes % 60 }, set: { minutes = (minutes / 60) * 60 + $0 })
    }

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            Picker("", selection: hour) {
                ForEach(0..<24, id: \.self) { Text(String(format: "%02d", $0)).tag($0) }
            }
            .labelsHidden().frame(width: 70)
            Text(":")
            Picker("", selection: minute) {
                ForEach(0..<60, id: \.self) { Text(String(format: "%02d", $0)).tag($0) }
            }
            .labelsHidden().frame(width: 70)
            Text(IST.label(forMinutes: minutes)).font(.caption).foregroundStyle(.secondary)
                .frame(width: 80, alignment: .leading)
        }
    }
}
