import Foundation

/// The escalating "request more time" friction gate.
///
/// Each extension this IST day requires a longer written reason and a longer
/// cooldown before it may be requested again. A successful submission suppresses
/// the block for `grantMinutes`. All reasons are appended to a log file.
@MainActor
final class GateController: ObservableObject {
    private let defaults = UserDefaults.standard

    @Published private(set) var extensionsToday: Int
    /// Block is suppressed (YouTube allowed) until this instant.
    @Published private(set) var suppressedUntil: Date?
    /// The gate may not be requested again until this instant.
    @Published private(set) var nextRequestAllowedAt: Date?

    // Tunables.
    let baseReasonLength = 300
    let lengthStep = 150
    let grantMinutes = 30
    let cooldownStepMinutes = 2

    private enum Keys {
        static let count = "gate.extensionsToday"
        static let day = "gate.day"
        static let suppressedUntil = "gate.suppressedUntil"
        static let nextAllowed = "gate.nextRequestAllowedAt"
    }

    enum GateError: Error { case tooShort(required: Int) }

    init() {
        extensionsToday = defaults.integer(forKey: Keys.count)
        suppressedUntil = defaults.object(forKey: Keys.suppressedUntil) as? Date
        nextRequestAllowedAt = defaults.object(forKey: Keys.nextAllowed) as? Date
        // Roll over if the stored gate-day is stale.
        let storedDay = defaults.string(forKey: Keys.day) ?? IST.dayKey()
        if storedDay != IST.dayKey() { resetForNewDay() }
    }

    func resetForNewDay() {
        extensionsToday = 0
        suppressedUntil = nil
        nextRequestAllowedAt = nil
        defaults.set(0, forKey: Keys.count)
        defaults.set(IST.dayKey(), forKey: Keys.day)
        defaults.removeObject(forKey: Keys.suppressedUntil)
        defaults.removeObject(forKey: Keys.nextAllowed)
    }

    /// Characters required for the *next* extension request.
    func requiredLength() -> Int { baseReasonLength + lengthStep * extensionsToday }

    /// Whether the block is currently suppressed (YouTube temporarily allowed).
    func isSuppressed(now: Date = Date()) -> Bool {
        if let until = suppressedUntil, now < until { return true }
        return false
    }

    /// Seconds remaining before the gate can be requested again (0 if available now).
    func cooldownRemaining(now: Date = Date()) -> Int {
        guard let next = nextRequestAllowedAt, now < next else { return 0 }
        return Int(next.timeIntervalSince(now).rounded(.up))
    }

    func canRequest(now: Date = Date()) -> Bool {
        !isSuppressed(now: now) && cooldownRemaining(now: now) == 0
    }

    /// Validate the reason and, if long enough, grant another `grantMinutes`.
    func submit(reason: String, now: Date = Date()) -> Result<Void, GateError> {
        let trimmed = reason.trimmingCharacters(in: .whitespacesAndNewlines)
        let required = requiredLength()
        guard trimmed.count >= required else {
            return .failure(.tooShort(required: required))
        }

        let grantEnd = now.addingTimeInterval(Double(grantMinutes * 60))
        let cooldown = Double(cooldownStepMinutes * extensionsToday * 60)
        suppressedUntil = grantEnd
        nextRequestAllowedAt = grantEnd.addingTimeInterval(cooldown)
        extensionsToday += 1

        defaults.set(extensionsToday, forKey: Keys.count)
        defaults.set(IST.dayKey(), forKey: Keys.day)
        defaults.set(suppressedUntil, forKey: Keys.suppressedUntil)
        defaults.set(nextRequestAllowedAt, forKey: Keys.nextAllowed)

        appendLog(reason: trimmed, now: now)
        return .success(())
    }

    private func appendLog(reason: String, now: Date) {
        let dir = NSSearchPathForDirectoriesInDomains(.applicationSupportDirectory, .userDomainMask, true).first
        guard let dir else { return }
        let folder = (dir as NSString).appendingPathComponent("StopYouTube")
        try? FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        let logPath = (folder as NSString).appendingPathComponent("reasons.log")

        let stamp = ISO8601DateFormatter().string(from: now)
        let entry = "[\(stamp)] extension #\(extensionsToday), \(reason.count) chars:\n\(reason)\n\n"
        if let data = entry.data(using: .utf8) {
            if let handle = FileHandle(forWritingAtPath: logPath) {
                handle.seekToEndOfFile()
                handle.write(data)
                try? handle.close()
            } else {
                try? data.write(to: URL(fileURLWithPath: logPath))
            }
        }
    }
}
