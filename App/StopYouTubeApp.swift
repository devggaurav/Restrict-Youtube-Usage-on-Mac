import SwiftUI
import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        AppController.shared.start()
    }
}

@main
struct StopYouTubeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @StateObject private var controller = AppController.shared

    var body: some Scene {
        MenuBarExtra {
            MenuContentView(controller: controller)
        } label: {
            Image(systemName: controller.isBlocked ? "lock.fill" : "play.tv")
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView(config: controller.config)
        }

        Window("Request More Time", id: "gate") {
            ReasonGateView(controller: controller)
        }
        .windowResizability(.contentSize)
    }
}
