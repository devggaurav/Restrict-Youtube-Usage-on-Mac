import SwiftUI

struct MenuContentView: View {
    @ObservedObject var controller: AppController
    @ObservedObject private var config: AppConfig
    @ObservedObject private var watch: WatchState
    @ObservedObject private var gate: GateController

    @Environment(\.openWindow) private var openWindow
    @Environment(\.openSettings) private var openSettings

    init(controller: AppController) {
        self.controller = controller
        self.config = controller.config
        self.watch = controller.watch
        self.gate = controller.gate
    }

    private var usedMinutes: String {
        String(format: "%.1f", Double(controller.usedSeconds) / 60.0)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: controller.isBlocked ? "lock.fill" : "play.tv")
                Text("StopYouTube").font(.headline)
            }

            Divider()

            Label(controller.statusLine, systemImage: statusIcon)
                .foregroundStyle(controller.isBlocked ? .red : .primary)

            Text("Watched today: \(usedMinutes) / \(config.limitMinutes) min")
                .font(.subheadline)
            ProgressView(value: min(Double(controller.usedSeconds), Double(controller.limitSeconds)),
                         total: Double(max(controller.limitSeconds, 1)))

            Text("Window: \(config.windowLabel)")
                .font(.caption).foregroundStyle(.secondary)

            if gate.extensionsToday > 0 {
                Text("Extensions used today: \(gate.extensionsToday)")
                    .font(.caption).foregroundStyle(.secondary)
            }

            if !controller.daemonInstalled {
                Divider()
                Label("Enforcement daemon not installed", systemImage: "exclamationmark.triangle.fill")
                    .font(.caption).foregroundStyle(.orange)
                Button("Install daemon (admin)…") { controller.installDaemon() }
            }

            Divider()

            if controller.isBlocked {
                Button(requestButtonTitle) { openWindow(id: "gate") }
                    .disabled(!gate.canRequest())
            }

            Button("Settings…") { openSettings() }
            Button("Quit StopYouTube") { NSApplication.shared.terminate(nil) }
        }
        .padding(14)
        .frame(width: 280)
    }

    private var statusIcon: String {
        if controller.isBlocked { return "lock.fill" }
        if controller.withinWindow { return "clock.fill" }
        return "moon.zzz.fill"
    }

    private var requestButtonTitle: String {
        let cooldown = gate.cooldownRemaining()
        if cooldown > 0 {
            return "Request more time (wait \(cooldown / 60)m \(cooldown % 60)s)"
        }
        return "Request more time (\(gate.requiredLength())+ chars)"
    }
}
