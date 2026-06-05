import AppKit

/// Reads the active-tab URL of the frontmost browser via AppleScript to decide
/// whether the user is currently looking at YouTube.
///
/// Supported: Safari, Chrome, Brave, Edge, Arc, Chromium, Vivaldi, Opera.
/// Firefox is not scriptable for tab URLs and is therefore not tracked.
struct BrowserMonitor {
    /// Chromium-family browsers expose `URL of active tab of front window`.
    private static let chromeFamily: Set<String> = [
        "com.google.Chrome",
        "com.google.Chrome.canary",
        "org.chromium.Chromium",
        "com.brave.Browser",
        "com.brave.Browser.beta",
        "com.microsoft.edgemac",
        "company.thebrowser.Browser",   // Arc
        "com.vivaldi.Vivaldi",
        "com.operasoftware.Opera",
    ]
    private static let safari = "com.apple.Safari"

    /// True if the frontmost app is a supported browser whose active tab is YouTube.
    func isWatchingYouTube() -> Bool {
        guard let bundleID = NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
              let url = activeTabURL(bundleID: bundleID) else {
            return false
        }
        return Self.isYouTube(url)
    }

    private func activeTabURL(bundleID: String) -> String? {
        let source: String
        if bundleID == Self.safari {
            source = "tell application id \"\(bundleID)\" to return URL of front document"
        } else if Self.chromeFamily.contains(bundleID) {
            source = "tell application id \"\(bundleID)\" to return URL of active tab of front window"
        } else {
            return nil
        }
        return Self.runAppleScript(source)
    }

    static func isYouTube(_ urlString: String) -> Bool {
        guard let url = URL(string: urlString), let host = url.host?.lowercased() else { return false }
        return host == "youtube.com" || host.hasSuffix(".youtube.com") || host == "youtu.be"
    }

    private static func runAppleScript(_ source: String) -> String? {
        var error: NSDictionary?
        guard let script = NSAppleScript(source: source) else { return nil }
        let output = script.executeAndReturnError(&error)
        if error != nil { return nil }   // not running / no window / permission denied
        return output.stringValue
    }
}
