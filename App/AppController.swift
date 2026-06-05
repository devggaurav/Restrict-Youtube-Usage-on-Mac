import SwiftUI
import AppKit

/// The brain: drives a 5-second poll loop that accumulates watch time, decides
/// the desired block state, and signals the daemon. Publishes status for the UI.
@MainActor
final class AppController: ObservableObject {
    static let shared = AppController()

    let config = AppConfig()
    let watch = WatchState()
    let gate = GateController()
    private let monitor = BrowserMonitor()
    private let daemon = DaemonClient()

    // Published UI state.
    @Published var isBlocked = false
    @Published var daemonInstalled = false
    @Published var watchingNow = false
    @Published var withinWindow = false

    private var timer: Timer?
    private var lastDay = IST.dayKey()
    private var lastWrittenBlocked: Bool?
    private let tickSeconds = 5

    private init() {}

    func start() {
        daemonInstalled = daemon.isDaemonInstalled()
        if !daemonInstalled { installDaemon() }

        timer = Timer.scheduledTimer(withTimeInterval: Double(tickSeconds), repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        tick()
    }

    /// Triggers the one-time privileged daemon install.
    func installDaemon() {
        guard let helper = Bundle.main.path(forResource: "stopyoutube-helperd", ofType: nil) else { return }
        daemonInstalled = daemon.installDaemon(helperSourcePath: helper)
    }

    private func tick() {
        let now = Date()

        // Daily rollover (IST): reset both the counter and the gate.
        let today = IST.dayKey()
        if today != lastDay {
            lastDay = today
            watch.resetIfNewDay()
            gate.resetForNewDay()
        } else {
            watch.resetIfNewDay()
        }

        let nowMinutes = IST.minutesOfDay(now)
        withinWindow = config.enabled && config.isWithinWindow(nowMinutes: nowMinutes)
        let suppressed = gate.isSuppressed(now: now)

        // Accumulate only while in-window, watching, and not within a granted suppression.
        watchingNow = monitor.isWatchingYouTube()
        if withinWindow && watchingNow && !suppressed {
            watch.add(seconds: tickSeconds)
        }

        // Single rule decides everything: block while enabled, in-window, over the
        // limit, and not currently suppressed by a granted extension.
        let overLimit = watch.accumulatedSeconds >= config.limitSeconds
        let desiredBlocked = config.enabled && withinWindow && overLimit && !suppressed

        if desiredBlocked != lastWrittenBlocked {
            daemon.writeState(blocked: desiredBlocked)
            lastWrittenBlocked = desiredBlocked
        }
        isBlocked = desiredBlocked
    }

    // MARK: - Derived UI values

    var usedSeconds: Int { watch.accumulatedSeconds }
    var limitSeconds: Int { config.limitSeconds }

    var statusLine: String {
        if !config.enabled { return "Disabled" }
        if isBlocked { return "Blocked — limit reached" }
        if gate.isSuppressed() { return "Extra time active" }
        if withinWindow { return watchingNow ? "Watching YouTube…" : "Active window" }
        return "Outside window"
    }

    /// Submit a reason to earn more time; re-evaluates immediately on success.
    func submitReason(_ reason: String) -> Result<Void, GateController.GateError> {
        let result = gate.submit(reason: reason)
        if case .success = result { tick() }
        return result
    }
}
