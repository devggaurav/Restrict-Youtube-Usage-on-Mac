import Foundation

/// Shared file locations, identifiers and the /etc/hosts block payload.
/// Compiled into BOTH the menu-bar app and the root daemon.
enum Paths {
    static let hostsFile = "/etc/hosts"

    /// World-readable dir created at install; the app (user) owns it so it can write state.json.
    static let sharedDir = "/usr/local/var/stopyoutube"
    static var stateFile: String { sharedDir + "/state.json" }
    static var daemonLog: String { sharedDir + "/helperd.log" }

    static let helperBinary = "/usr/local/libexec/stopyoutube-helperd"
    static let launchDaemonPlist = "/Library/LaunchDaemons/com.gaurav.stopyoutube.helper.plist"
    static let daemonLabel = "com.gaurav.stopyoutube.helper"

    static let markerStart = "# === STOPYOUTUBE START ==="
    static let markerEnd = "# === STOPYOUTUBE END ==="

    /// The block inserted into /etc/hosts between the markers.
    /// Covers both IPv4 (127.0.0.1) and IPv6 (::1) so an IPv6-capable browser
    /// can't bypass the block via an AAAA lookup.
    static let blockBody = """
    \(markerStart)
    127.0.0.1 youtube.com
    127.0.0.1 www.youtube.com
    127.0.0.1 m.youtube.com
    127.0.0.1 youtu.be
    127.0.0.1 www.youtu.be
    ::1 youtube.com
    ::1 www.youtube.com
    ::1 m.youtube.com
    ::1 youtu.be
    ::1 www.youtu.be
    \(markerEnd)
    """
}
