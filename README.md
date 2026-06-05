# StopYouTube

A macOS menu-bar app that limits YouTube watching. During a configurable daily window
(default **1:00 PM – 8:00 PM IST**) it tracks how long YouTube is your active browser tab.
Once you've watched **30 minutes**, it blocks `youtube.com` in **every** browser for the rest
of the window. The counter resets each day.

To get back in early you must pass an **escalating friction gate**: type a long written reason
(starts at 300 characters, grows by 150 each time) to earn another 30 minutes, with a growing
cooldown between requests. Every reason is logged.

Blocking is enforced by a small **root daemon** that owns `/etc/hosts`, re-applies the block
within ~2 seconds if you tamper with the file, and sets the immutable (`chflags`) lock while
blocked.

## Build

No Xcode project or extra tooling needed:

```bash
./build.sh
open build/StopYouTube.app
```

(Prefer Xcode? `brew install xcodegen && xcodegen generate` uses the included `project.yml`.)

## First launch

1. A menu-bar icon appears (no Dock icon).
2. You're prompted **once** for your admin password — this installs the enforcement daemon to
   `/usr/local/libexec` and `/Library/LaunchDaemons`.
3. The first time it reads a browser's tab URL, macOS asks permission under **System Settings →
   Privacy & Security → Automation** — allow StopYouTube to control your browser(s).

## Settings

Open via the menu's **Settings…**: enable/disable, set the window start/end (in IST), the limit
in minutes, and launch-at-login.

## Quick test

1. Settings → set the window to span *now* and the limit to **1 minute**.
2. Keep a YouTube tab in the foreground ~1 min → the menu shows watch time climbing; at the limit
   YouTube stops loading in all browsers (`cat /etc/hosts` shows the `STOPYOUTUBE` block).
3. **Auto-heal:** `sudo chflags nouchg /etc/hosts && sudo sed -i '' '/STOPYOUTUBE START/,/STOPYOUTUBE END/d' /etc/hosts`
   → within ~2s the daemon re-adds it. `ls -lO /etc/hosts` shows the `uchg` flag.
4. **Gate:** menu → *Request more time* → type ≥300 chars → 30 min granted; request again and the
   requirement is 450 chars with a cooldown. Reasons are logged to
   `~/Library/Application Support/StopYouTube/reasons.log`.
5. Restore the real window (13:00–20:00) and 30-min limit.

## Supported browsers

Safari, Chrome, Brave, Edge, Arc, Chromium, Vivaldi, Opera. The block itself (`/etc/hosts`)
applies system-wide, but watch-time *tracking* uses the active-tab URL, which Firefox doesn't
expose to AppleScript.

## Uninstall

```bash
sudo ./uninstall.sh
```

Stops and removes the daemon, unlocks and cleans `/etc/hosts`, flushes DNS.

## How it works

- **App (user)** — `App/`: a 5s timer polls the frontmost browser's active-tab URL
  (`BrowserMonitor`), accumulates watch seconds within the IST window (`WatchState`, `AppConfig`,
  `IST`), runs the escalating gate (`GateController`), and writes the desired block state to
  `/usr/local/var/stopyoutube/state.json` (`DaemonClient`). `AppController` ties it together;
  SwiftUI views provide the menu, settings, and gate window.
- **Daemon (root)** — `Daemon/main.swift`: every 2s it reconciles `/etc/hosts` to the desired
  state, auto-healing tampering and managing the immutable flag + DNS flush.
- **Shared** — `Shared/`: `Paths` (locations, markers, block payload) and `BlockState` (the
  Codable signal), compiled into both binaries.

## Limitations (by design)

- Counts a *foregrounded* YouTube tab, not literal video playback (the URL-polling trade-off).
- Firefox active-tab URL isn't readable via AppleScript → not tracked.
- Blocks the whole `youtube.com` domain, not just video pages.
- **Not parental-control grade.** On your own Mac, an admin who knows `launchctl` can unload the
  daemon. The goal is strong friction for self-discipline, not an un-bypassable lock. The daemon
  trusts the app's state signal; a hardening path is to move the schedule/limit logic into the
  root daemon so root is the sole authority.
