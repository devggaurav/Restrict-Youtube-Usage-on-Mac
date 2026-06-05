import Foundation

// Root launchd daemon. Reconciles /etc/hosts to the desired state every 2s,
// auto-healing any tampering and (un)setting the immutable flag accordingly.

final class Enforcer {

    /// The app's desired block state. Missing/unreadable state → not blocked.
    func desiredBlocked() -> Bool {
        guard let data = FileManager.default.contents(atPath: Paths.stateFile),
              let state = try? JSONDecoder().decode(BlockState.self, from: data) else {
            return false
        }
        return state.blocked
    }

    func hostsContents() -> String {
        (try? String(contentsOfFile: Paths.hostsFile, encoding: .utf8)) ?? ""
    }

    func hasBlock(_ contents: String) -> Bool {
        contents.contains(Paths.markerStart)
    }

    /// Remove any existing marked block, returning the hosts text with trailing
    /// whitespace/newlines trimmed (so re-applying is clean and idempotent).
    func stripBlock(_ contents: String) -> String {
        var copy = contents
        if let start = contents.range(of: Paths.markerStart),
           let end = contents.range(of: Paths.markerEnd),
           end.upperBound >= start.lowerBound {
            copy.removeSubrange(start.lowerBound..<end.upperBound)
        }
        while copy.hasSuffix("\n") || copy.hasSuffix(" ") || copy.hasSuffix("\t") {
            copy.removeLast()
        }
        return copy
    }

    func setImmutable(_ on: Bool) {
        run("/usr/bin/chflags", [on ? "uchg" : "nouchg", Paths.hostsFile])
    }

    func writeHosts(_ contents: String) {
        setImmutable(false)   // must clear lock before writing
        do {
            try contents.write(toFile: Paths.hostsFile, atomically: true, encoding: .utf8)
        } catch {
            FileHandle.standardError.write(Data("write failed: \(error)\n".utf8))
        }
        flushDNS()
    }

    func flushDNS() {
        run("/usr/bin/dscacheutil", ["-flushcache"])
        run("/usr/bin/killall", ["-HUP", "mDNSResponder"])
    }

    /// One reconciliation pass.
    func enforce() {
        let desired = desiredBlocked()
        let contents = hostsContents()
        let present = hasBlock(contents)

        switch (desired, present) {
        case (true, false):
            // Block wanted but missing (fresh or tampered) → (re)apply + lock.
            let base = stripBlock(contents)
            let newContents = base.isEmpty
                ? Paths.blockBody + "\n"
                : base + "\n\n" + Paths.blockBody + "\n"
            writeHosts(newContents)
            setImmutable(true)
        case (true, true):
            // Block present. If its contents drifted (partial tamper or an
            // updated payload), rewrite it; then keep it locked.
            if !contents.contains(Paths.blockBody) {
                let base = stripBlock(contents)
                let newContents = base.isEmpty
                    ? Paths.blockBody + "\n"
                    : base + "\n\n" + Paths.blockBody + "\n"
                writeHosts(newContents)
            }
            setImmutable(true)
        case (false, true):
            // Block no longer wanted → remove + unlock.
            let base = stripBlock(contents)
            writeHosts(base.isEmpty ? "" : base + "\n")
            setImmutable(false)
        case (false, false):
            break
        }
    }

    @discardableResult
    private func run(_ path: String, _ args: [String]) -> Int32 {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = args
        do {
            try process.run()
            process.waitUntilExit()
            return process.terminationStatus
        } catch {
            return -1
        }
    }
}

let enforcer = Enforcer()
enforcer.enforce()

let timer = Timer(timeInterval: 2.0, repeats: true) { _ in
    enforcer.enforce()
}
RunLoop.main.add(timer, forMode: .common)
RunLoop.main.run()
