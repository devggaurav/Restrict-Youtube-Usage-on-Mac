import Foundation

/// User-tunable configuration, persisted in UserDefaults.
/// Window bounds are stored as minutes-from-midnight in IST.
@MainActor
final class AppConfig: ObservableObject {
    private let defaults = UserDefaults.standard

    @Published var enabled: Bool {
        didSet { defaults.set(enabled, forKey: Keys.enabled) }
    }
    @Published var windowStartMinutes: Int {
        didSet { defaults.set(windowStartMinutes, forKey: Keys.windowStart) }
    }
    @Published var windowEndMinutes: Int {
        didSet { defaults.set(windowEndMinutes, forKey: Keys.windowEnd) }
    }
    @Published var limitMinutes: Int {
        didSet { defaults.set(limitMinutes, forKey: Keys.limit) }
    }

    private enum Keys {
        static let enabled = "enabled"
        static let windowStart = "windowStartMinutes"
        static let windowEnd = "windowEndMinutes"
        static let limit = "limitMinutes"
    }

    init() {
        enabled = (defaults.object(forKey: Keys.enabled) as? Bool) ?? true
        windowStartMinutes = (defaults.object(forKey: Keys.windowStart) as? Int) ?? (13 * 60) // 1:00 PM IST
        windowEndMinutes = (defaults.object(forKey: Keys.windowEnd) as? Int) ?? (20 * 60)     // 8:00 PM IST
        limitMinutes = (defaults.object(forKey: Keys.limit) as? Int) ?? 30
    }

    var limitSeconds: Int { limitMinutes * 60 }

    /// True when `nowMinutes` (minutes-of-day IST) falls inside the window.
    /// Handles windows that wrap past midnight.
    func isWithinWindow(nowMinutes: Int) -> Bool {
        if windowStartMinutes <= windowEndMinutes {
            return nowMinutes >= windowStartMinutes && nowMinutes < windowEndMinutes
        } else {
            return nowMinutes >= windowStartMinutes || nowMinutes < windowEndMinutes
        }
    }

    var windowLabel: String {
        "\(IST.label(forMinutes: windowStartMinutes)) – \(IST.label(forMinutes: windowEndMinutes)) IST"
    }
}
