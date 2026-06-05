import Foundation

/// Tracks cumulative YouTube watch seconds for the current IST day.
@MainActor
final class WatchState: ObservableObject {
    private let defaults = UserDefaults.standard

    @Published private(set) var accumulatedSeconds: Int
    private var lastResetDay: String

    private enum Keys {
        static let seconds = "accumulatedSeconds"
        static let day = "lastResetDay"
    }

    init() {
        accumulatedSeconds = defaults.integer(forKey: Keys.seconds)
        lastResetDay = defaults.string(forKey: Keys.day) ?? IST.dayKey()
    }

    /// Resets the counter when the IST day changes. Returns true if a reset happened.
    @discardableResult
    func resetIfNewDay() -> Bool {
        let today = IST.dayKey()
        guard today != lastResetDay else { return false }
        lastResetDay = today
        accumulatedSeconds = 0
        defaults.set(today, forKey: Keys.day)
        defaults.set(0, forKey: Keys.seconds)
        return true
    }

    func add(seconds: Int) {
        accumulatedSeconds += seconds
        defaults.set(accumulatedSeconds, forKey: Keys.seconds)
    }
}
