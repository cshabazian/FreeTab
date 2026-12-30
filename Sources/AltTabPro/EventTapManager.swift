// FreeTab - a Cmd-Tab-style window switcher for macOS.
// Copyright (C) 2026 Chip Shabazian
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program.  If not, see <https://www.gnu.org/licenses/>.

import Cocoa
import ApplicationServices

/// Captures keyboard input for the switcher UI.
///
/// IMPORTANT: This uses event MONITORS, never a CGEvent tap. Monitors are passive
/// observers — they cannot swallow, modify, or reroute keystrokes, so system‑wide
/// input and the user's keyboard/input‑source settings are never affected.
///
/// Two monitors are used:
///  • LOCAL monitor: handles Escape and Tab while the switcher window is key.
///  • GLOBAL monitor (passive, flagsChanged only): detects the Option *release*
///    no matter which app is frontmost. Without it, the release event is delivered
///    to the previously active app and the confirm‑on‑release gesture never fires.
final class EventTapManager {
    static let shared = EventTapManager()
    private var localMonitor: Any?
    private var globalMonitor: Any?
    /// Whether Option is currently held down (seeded from live modifier state at start,
    /// because the Option‑press flagsChanged arrives before the monitor exists).
    private var optionIsDown = false

    private init() {}

    /// Called every time the Option‑Tab hot‑key fires. The Carbon hot‑key can only
    /// trigger while Option is physically held, so this is an authoritative signal —
    /// far more reliable than sampling NSEvent.modifierFlags or waiting for the
    /// Option‑press flagsChanged (which may be missed or arrive while the switcher
    /// is hidden). Without this, confirm‑on‑release fails on every other invocation.
    func noteHotKeyTriggered() {
        optionIsDown = true
    }

    func start() {
        // Seed from live modifier state (covers the case where Option was pressed
        // before the monitors existed). Re‑seeds on every call, not just the first.
        if NSEvent.modifierFlags.contains(.option) {
            optionIsDown = true
        }
        guard localMonitor == nil else { return }

        localMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { event in
            if event.type == .flagsChanged {
                // Track modifier state even when the switcher is hidden so the
                // flag is always consistent with reality.
                if event.modifierFlags.contains(.option) {
                    self.optionIsDown = true
                } else if self.optionIsDown {
                    self.optionIsDown = false
                    if SwitcherWindowController.shared.window?.isVisible == true {
                        self.confirmOrClose(source: "local monitor")
                    }
                    return nil
                }
                return event
            }

            // keyDown — only act while the switcher is on screen.
            guard SwitcherWindowController.shared.window?.isVisible == true else { return event }
            // Escape closes the switcher.
            if event.keyCode == 53 {
                logMessage("[EventTapManager] Escape pressed → closing switcher")
                SwitcherWindowController.shared.window?.close()
                return nil
            }
            // Fallback cycling in case the Tab keystroke reaches us directly.
            if event.keyCode == 48 && event.modifierFlags.contains(.option) {
                SwitcherModel.shared.advanceSelection()
                return nil
            }
            return event
        }

        // Passive global monitor: observes modifier changes only (never consumes them)
        // so the Option release is caught even when another app is frontmost.
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.flagsChanged]) { event in
            if event.modifierFlags.contains(.option) {
                self.optionIsDown = true
            } else if self.optionIsDown {
                self.optionIsDown = false
                guard SwitcherWindowController.shared.window?.isVisible == true else { return }
                self.confirmOrClose(source: "global monitor")
            }
        }
        logMessage("[EventTapManager] Monitors started (local + passive global, no event tap)")
    }

    /// Confirms the current selection (or closes the switcher if nothing is selected).
    private func confirmOrClose(source: String) {
        if let win = SwitcherModel.shared.selected {
            logMessage("[EventTapManager] Option released (\(source)) → confirming selection")
            SwitcherModel.shared.confirmSelection(win)
        } else {
            logMessage("[EventTapManager] Option released (\(source)), no selection → closing switcher")
            SwitcherWindowController.shared.window?.close()
        }
    }

    func stop() {
        if let m = localMonitor {
            NSEvent.removeMonitor(m)
            self.localMonitor = nil
        }
        if let m = globalMonitor {
            NSEvent.removeMonitor(m)
            self.globalMonitor = nil
        }
        optionIsDown = false
    }
}