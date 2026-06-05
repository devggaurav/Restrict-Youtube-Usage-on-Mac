<div align="center">

# 🛑 StopYouTube

### Your willpower called in sick. This is its backup.

**A macOS menu-bar app that lets you watch *some* YouTube — then locks the door.**

Set your hours. Set your daily limit. When you blow past it, YouTube goes dark in **every browser** —
and the only way back in is to *write your way out*.

![Platform](https://img.shields.io/badge/platform-macOS%2014%2B-black?logo=apple)
![Language](https://img.shields.io/badge/Swift-5-orange?logo=swift)
![UI](https://img.shields.io/badge/SwiftUI-MenuBarExtra-blue)
![Build](https://img.shields.io/badge/build-swiftc%20·%20no%20Xcode%20needed-success)
![License](https://img.shields.io/badge/license-MIT-green)

</div>

---

<!--
📸 SCREENSHOTS — add images here to make the repo pop, then uncomment this block:

<div align="center">
  <img src="docs/menubar.png" width="320" alt="Menu bar timer" />
  <img src="docs/reason-gate.png" width="420" alt="The escalating reason gate" />
</div>

Capture them from the running app (⌘⇧4 then Space to grab a single window),
save into a `docs/` folder, and `git add docs/*.png`.
-->

## 😵‍💫 The problem

You open YouTube for *one* tutorial. Ninety minutes later you know how octopuses sleep, why
planes don't have parachutes, and which knife is best for cutting tomatoes. Browser blockers? You
disable them in two clicks without even thinking.

**StopYouTube fixes that** — not by being mean, but by being *annoying at exactly the right moment.*

## ✨ How it works

> ⏱️ **You get a window + a budget.** e.g. *1:00 PM – 8:00 PM, 30 minutes a day.*
>
> 📺 **It watches what you watch.** A tiny menu-bar timer counts only the minutes YouTube is your
> active tab — across Safari, Chrome, Brave, Edge, Arc, and more.
>
> 🔒 **Hit the limit → the door locks.** `youtube.com` stops resolving in *every* browser (IPv4 **and**
> IPv6). No "pause," no "just 5 more minutes."
>
> ✍️ **Want back in? Earn it.** Type a **300-character** honest reason for why you need it. Pass, and
> you get 30 more minutes. Ask again? Now it's **450 characters.** Then **600.** Plus a cooldown.
> The friction grows until "eh, never mind" wins.
>
> 🩹 **Tried to cheat?** A root daemon owns `/etc/hosts`, re-applies the block within ~2 seconds of any
> tampering, and locks the file. Editing it back is a fight you'll lose.

## 🧠 The clever bit: the escalating "reason gate"

Most blockers have an off switch. This one has a **toll booth that gets more expensive every time.**

| Request | Reason required | Reward |
|:------:|:---------------:|:------:|
| 1st    | 300 characters  | +30 min |
| 2nd    | 450 characters  | +30 min (after cooldown) |
| 3rd    | 600 characters  | +30 min (longer cooldown) |
| …      | +150 each time  | … |

By the third paragraph explaining why you *absolutely must* watch one more video, you've usually
talked yourself out of it. Every reason is saved to a log — a little mirror for your future self.

## 🚀 Try it in 60 seconds

```bash
git clone https://github.com/devggaurav/Restrict-Youtube-Usage-on-Mac.git
cd Restrict-Youtube-Usage-on-Mac
./build.sh
open build/StopYouTube.app
```

No Xcode project, no dependencies — just `swiftc`. (Prefer Xcode? `brew install xcodegen && xcodegen generate`.)

**On first launch:**
1. 🧭 A timer icon appears in your menu bar (no Dock clutter).
2. 🔑 You're asked **once** for your admin password — this installs the auto-healing daemon.
3. ✅ macOS asks to let StopYouTube read your browser's tab URL → **Allow** it
   (*System Settings → Privacy & Security → Automation*). That's how it counts your minutes.

Then open the menu → **Settings…** to set your window, daily limit, and *Launch at login*. Done. 🎉

> 💡 **Want to see it bite immediately?** Set the window to *now* and the limit to **1 minute**, watch
> YouTube for a bit, then open a fresh tab. 🚫

## 🧩 What's under the hood

```
┌──────────────────────────────┐        state.json        ┌───────────────────────────┐
│  StopYouTube.app  (you)       │  ───────────────────────▶ │  helper daemon  (root)     │
│  • polls active-tab URL       │   "block: true/false"     │  • owns /etc/hosts         │
│  • counts watch time (IST)    │                           │  • auto-heals every ~2s    │
│  • runs the escalating gate   │                           │  • sets the immutable lock │
│  • SwiftUI menu bar + settings│                           │  • flushes DNS             │
└──────────────────────────────┘                           └───────────────────────────┘
```

- **App** (`App/`) — the brain & UI: detection, timing, the gate, SwiftUI menu/settings/gate windows.
- **Daemon** (`Daemon/`) — a tiny root enforcer that makes the block stick.
- **Shared** (`Shared/`) — the block payload + the state contract, compiled into both.

All scheduling is computed in **IST (Asia/Kolkata)** regardless of your Mac's timezone.

## 🌐 Supported browsers

**Safari · Chrome · Brave · Edge · Arc · Chromium · Vivaldi · Opera**

The block itself is system-wide (it's DNS-level), so *everything* is blocked. Watch-time *tracking*
reads the active-tab URL — which Firefox doesn't expose to AppleScript, so Firefox time isn't counted.

## 🧹 Uninstall

```bash
sudo ./uninstall.sh
```

Stops the daemon, unlocks and cleans `/etc/hosts`, flushes DNS. Gone without a trace.

## ⚖️ Honest limitations

This is a **self-discipline tool, not parental-control software.** Be clear-eyed about it:

- 🟡 It counts a *foregrounded* YouTube tab, not literal video playback.
- 🟡 Firefox watch-time isn't tracked (the block still applies to it).
- 🟡 It blocks the whole `youtube.com` domain, not just `/watch` pages.
- 🟡 On *your own* Mac, an admin who knows `launchctl` can ultimately unload the daemon. The goal is
  to make quitting **deliberate and effortful** — not impossible. (Hardening path: move the
  schedule/limit logic into the root daemon so the app can't be spoofed.)

## 🤝 Contributing

Issues and PRs welcome — IPv6 edge cases, more browsers, a real app icon, or a Network-Extension
enforcement mode would all be great additions.

---

<div align="center">

**Built for anyone who has ever whispered "just one more video" at 2 AM.** 🌙

⭐ Star it if it saved you an hour today.

</div>
