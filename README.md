# FreeTab

FreeTab is a free and open-source window switcher for macOS, licensed under the
[GNU GPL v3](LICENSE). It brings Cmd‑Tab‑style switching — extended to *every
window* — to the **Option‑Tab** hotkey.

Hold **Option** and tap **Tab** to bring up a list of every open window. Each
window of a multi-window app is listed separately, minimized windows and windows
of hidden (Cmd‑H) apps included. Release **Option** and you're switched to the
highlighted window — minimized or hidden windows are restored and brought to the
front automatically.

FreeTab runs as a menu bar background app: no Dock icon, no windows until you
press the hotkey, no telemetry, no network access.

## Features

- **Cmd‑Tab‑equivalent coverage** — every regular app and every window, the same
  set Cmd‑Tab shows
- **Per-window switching** — windows of multi-window apps are listed separately
  so you can jump straight to a specific window
- **Minimized & hidden windows** — listed, and restored automatically when
  selected
- **Window titles & app icons** — titles come from the Accessibility API; icons
  come from the running app
- **Duplicate collapsing** — apps whose windows report no title (like some
  Electron apps) appear once, not N times
- **Release to switch** — confirm by releasing Option, Cmd‑Tab style; tap Tab to
  keep cycling; Escape cancels
- **List & grid styles** — switch live from Settings
- **Per-app exclusions** — pick from your running apps to keep them out of the
  switcher
- **Menu bar app** — Settings and Quit from the status icon; no Dock presence
- **Lightweight & private** — no network calls, no telemetry, everything runs
  locally

## Requirements

- macOS 13 (Ventura) or later, Apple Silicon or Intel

## Installation

1. Download `FreeTab-<version>.dmg` (from the project's Releases page, or build
   it yourself — see [BUILDING.md](BUILDING.md)).
2. Open the `.dmg` and drag **FreeTab** onto the **Applications** folder.
3. **First launch — Gatekeeper.** FreeTab is free software and is not notarized
   by Apple, so macOS may report it "can't be checked for malicious software".
   To open it anyway: **right‑click (Control‑click) FreeTab in Applications →
   Open → Open**. You can also allow it from **System Settings → Privacy &
   Security** ("Open Anyway" next to the FreeTab message).
4. **Grant Accessibility permission (required).** FreeTab needs Accessibility
   access to list, restore, and raise other apps' windows. macOS prompts on
   first launch; if you dismiss the prompt, enable it later in **System
   Settings → Privacy & Security → Accessibility** (toggle **FreeTab** on), then
   quit and relaunch FreeTab from its menu bar icon.
5. Look for the FreeTab icon in the menu bar (top right of the screen). There
   is no Dock icon and no window at launch — that's intentional.

> **Note:** if another app already claims Option‑Tab (for example AltTab), quit
> or reconfigure it — macOS delivers a given hotkey to only one app.

## Using FreeTab

| Action | Result |
|---|---|
| Hold **Option**, tap **Tab** | Show the switcher |
| Keep holding Option, tap **Tab** repeatedly | Cycle through windows |
| Release **Option** | Switch to the highlighted window (restores it if minimized/hidden) |
| **Escape** | Close the switcher without switching |
| Click the menu bar icon | **Settings…** / **Quit FreeTab** |

## Settings

Open **Settings…** from the menu bar icon:

- **Switcher style** — List (vertical rows, default) or Grid. Applies
  immediately, no restart needed.
- **Launch at login** — on by default; FreeTab registers itself as a login
  item so the switcher is always ready. Toggle it off to start FreeTab
  manually. (Also visible in **System Settings → General → Login Items**.)
- **Excluded applications** — add or remove running apps to keep them out of
  the switcher list.
- **Hot‑key** — shows the current combo (Option‑Tab).

## Building from source

Full instructions — including how to package a `.app`/`.dmg` and how code
signing affects the privacy permissions — live in
[BUILDING.md](BUILDING.md).

Quick version:

```bash
git clone <your-repo-url>
cd AltTabPro
Scripts/make_release.sh --dmg   # → build/FreeTab.app + dist/FreeTab-<version>.dmg
```

## Project layout

```
AltTabPro/
├─ Sources/AltTabPro/
│   ├─ App.swift               # Menu-bar app entry point, permissions, hotkey setup
│   ├─ ShortcutRegistry.swift  # Carbon hotkey registration & dispatch
│   ├─ EventTapManager.swift   # Option-release detection (passive monitors)
│   ├─ SwitcherModel.swift     # Window list state, selection, confirm/restore
│   ├─ SwitcherWindow.swift    # Switcher window & list/grid UI
│   ├─ WindowProvider.swift    # Cmd-Tab-equivalent per-window enumeration
│   ├─ WindowInfo.swift        # Window model
│   ├─ PreferencesManager.swift# UserDefaults-backed preferences
│   ├─ PreferencesView.swift   # Settings UI
│   ├─ LaunchAtLogin.swift     # Login-item registration (SMAppService)
│   ├─ PreviewView.swift       # App-icon preview cells
│   ├─ AutoSizer.swift         # Switcher sizing helpers
│   ├─ SearchEngine.swift      # (reserved) search support
│   └─ Logging.swift           # Development log
├─ Packaging/
│   ├─ Info.plist              # Bundle template (LSUIElement background app)
│   └─ FreeTab.png             # Source icon for app icon + menu bar
├─ Scripts/
│   └─ make_release.sh         # Build → bundle → sign → .dmg
├─ BUILDING.md                 # Build-from-source instructions
├─ LICENSE                     # GNU GPL v3
└─ README.md
```

## Contributing

Contributions are welcome under the same license:

1. Fork the repo and create a feature branch.
2. Make your changes; keep the app dependency-free (SwiftPM only).
3. Open a pull request describing what changed and why.

## License

FreeTab is free software: you can redistribute it and/or modify it under the
terms of the GNU General Public License as published by the Free Software
Foundation, either version 3 of the License, or (at your option) any later
version. See [LICENSE](LICENSE) for the full text.

Copyright (C) 2026 Chip Shabazian
