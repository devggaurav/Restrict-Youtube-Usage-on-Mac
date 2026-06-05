import Foundation

/// All scheduling math is done in India Standard Time (Asia/Kolkata),
/// independent of the Mac's own timezone.
enum IST {
    static var timeZone: TimeZone { TimeZone(identifier: "Asia/Kolkata")! }

    private static var calendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        return cal
    }

    /// Minutes elapsed since midnight IST for the given instant.
    static func minutesOfDay(_ date: Date = Date()) -> Int {
        let c = calendar.dateComponents([.hour, .minute], from: date)
        return (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }

    /// Stable per-day key (e.g. "2026-6-4") used to detect day rollover in IST.
    static func dayKey(_ date: Date = Date()) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return "\(c.year ?? 0)-\(c.month ?? 0)-\(c.day ?? 0)"
    }

    /// "1:00 PM" style label for a minutes-of-day value.
    static func label(forMinutes minutes: Int) -> String {
        let h24 = (minutes / 60) % 24
        let m = minutes % 60
        let ampm = h24 < 12 ? "AM" : "PM"
        var h12 = h24 % 12
        if h12 == 0 { h12 = 12 }
        return String(format: "%d:%02d %@", h12, m, ampm)
    }
}
