import Foundation

/// Bridges the app to the root enforcement daemon: writes desired state and
/// performs the one-time privileged install.
struct DaemonClient {

    func isDaemonInstalled() -> Bool {
        FileManager.default.fileExists(atPath: Paths.launchDaemonPlist)
            && FileManager.default.fileExists(atPath: Paths.helperBinary)
    }

    /// Write the desired block state for the daemon to reconcile.
    func writeState(blocked: Bool) {
        let state = BlockState(blocked: blocked)
        guard let data = try? JSONEncoder().encode(state) else { return }
        try? data.write(to: URL(fileURLWithPath: Paths.stateFile), options: .atomic)
    }

    /// Install the helper daemon. Prompts for the admin password once via osascript.
    /// `helperSourcePath` is the bundled daemon binary to copy into place.
    /// Returns true on success.
    @discardableResult
    func installDaemon(helperSourcePath: String) -> Bool {
        let user = NSUserName()
        let script = Self.installScript(helperSource: helperSourcePath, user: user)

        let tmp = NSTemporaryDirectory() + "stopyoutube_install_\(ProcessInfo.processInfo.processIdentifier).sh"
        do {
            try script.write(toFile: tmp, atomically: true, encoding: .utf8)
        } catch {
            return false
        }
        defer { try? FileManager.default.removeItem(atPath: tmp) }

        // Run the script as root. The single admin prompt covers the whole install.
        let osa = "do shell script \"/bin/sh \" & quoted form of \"\(tmp)\" with administrator privileges"
        var error: NSDictionary?
        NSAppleScript(source: osa)?.executeAndReturnError(&error)
        if error != nil { return false }
        return isDaemonInstalled()
    }

    private static func installScript(helperSource: String, user: String) -> String {
        """
        set -e
        mkdir -p /usr/local/libexec "\(Paths.sharedDir)" /Library/LaunchDaemons
        cp "\(helperSource)" "\(Paths.helperBinary)"
        chmod 755 "\(Paths.helperBinary)"
        chown root:wheel "\(Paths.helperBinary)"
        # The app (running as the user) must be able to write state.json.
        chown "\(user)":staff "\(Paths.sharedDir)"
        chmod 755 "\(Paths.sharedDir)"

        cat > "\(Paths.launchDaemonPlist)" <<'PLIST'
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
        <plist version="1.0">
        <dict>
            <key>Label</key>
            <string>\(Paths.daemonLabel)</string>
            <key>ProgramArguments</key>
            <array>
                <string>\(Paths.helperBinary)</string>
            </array>
            <key>RunAtLoad</key>
            <true/>
            <key>KeepAlive</key>
            <true/>
            <key>StandardErrorPath</key>
            <string>\(Paths.daemonLog)</string>
            <key>StandardOutPath</key>
            <string>\(Paths.daemonLog)</string>
        </dict>
        </plist>
        PLIST

        chown root:wheel "\(Paths.launchDaemonPlist)"
        chmod 644 "\(Paths.launchDaemonPlist)"

        launchctl bootout system "\(Paths.launchDaemonPlist)" 2>/dev/null || true
        launchctl bootstrap system "\(Paths.launchDaemonPlist)"
        launchctl enable system/\(Paths.daemonLabel) 2>/dev/null || true
        """
    }
}
