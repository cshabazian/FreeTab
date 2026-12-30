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

import Foundation
import SwiftUI

final class SwitcherModel: ObservableObject {
    static let shared = SwitcherModel()
    @Published var windows: [WindowInfo] = []
    @Published var selected: WindowInfo?
    private init() {}
    func loadWindows() {
        let all = WindowProvider.shared.fetchWindows()
        let excluded = PreferencesManager.shared.excludedBundleIDs
        let filtered = all.filter { !excluded.contains($0.bundleID) }
        windows = collapseSameNameEntries(filtered)
        // Pre‑select the first entry so that releasing Option immediately
        // confirms something even if the user never taps Tab.
        selected = windows.first
        // Log loaded windows for verification (file + console)
        logMessage("[SwitcherModel] Loaded \(windows.count) windows:")
        for win in windows {
            logMessage("[SwitcherModel] Window ID:\(win.windowID) title:'\(win.title)' app:'\(win.appName)' bundleID:'\(win.bundleID)' onScreen:\(win.isOnScreen) minimized:\(win.isMinimized) hidden:\(win.isHidden)")
        }
    }

    /// Collapse entries that would display the same name into one entry per app.
    /// The displayed name is the window title, or the app name when the window
    /// has no title — so an app with several untitled windows (e.g. Claude with
    /// three blank entries) appears once instead of three times. The kept
    /// representative prefers an on‑screen window and one with a real title.
    private func collapseSameNameEntries(_ input: [WindowInfo]) -> [WindowInfo] {
        func label(_ w: WindowInfo) -> String { w.title.isEmpty ? w.appName : w.title }
        func rank(_ w: WindowInfo) -> (Int, Int) { (w.title.isEmpty ? 0 : 1, w.isOnScreen ? 1 : 0) }
        var order: [String] = []
        var best: [String: WindowInfo] = [:]
        for w in input {
            // Group within the same app only — never merge two different apps.
            let key = "\(w.pid)|\(label(w))"
            if let existing = best[key] {
                if rank(w) > rank(existing) { best[key] = w }
            } else {
                order.append(key)
                best[key] = w
            }
        }
        let collapsed = order.compactMap { best[$0] }
        if collapsed.count != input.count {
            logMessage("[SwitcherModel] Collapsed \(input.count - collapsed.count) duplicate same‑name entries")
        }
        return collapsed
    }
    func advanceSelection() {
        guard !windows.isEmpty else { return }
        if let current = selected, let idx = windows.firstIndex(where: { $0.id == current.id }) {
            let next = (idx + 1) % windows.count
            selected = windows[next]
        } else {
            selected = windows.first
        }
    }

    /// Activates the chosen window, restoring it if it isn't visible
    /// (minimized, off‑screen, or belonging to a hidden app), then closes the switcher.
    func confirmSelection(_ win: WindowInfo) {
        logMessage("[SwitcherModel] Confirming window ID:\(win.windowID) title:'\(win.title)' app:'\(win.appName)' minimized:\(win.isMinimized) onScreen:\(win.isOnScreen) hidden:\(win.isHidden)")
        let app = NSRunningApplication(processIdentifier: win.pid)
        if let app = app, app.isHidden {
            app.unhide()
        }
        app?.activate(options: [.activateAllWindows, .activateIgnoringOtherApps])

        // Restore the window whenever it isn't currently visible — not just when
        // the minimized flag is set. Off‑screen windows (another Space, hidden
        // app, etc.) often report minimized:false, so the old check left them
        // stuck in the Dock after selection.
        let needsRestore = win.isMinimized || !win.isOnScreen || win.isHidden
        if needsRestore {
            let setResult = AXUIElementSetAttributeValue(win.axElement, kAXMinimizedAttribute as CFString, kCFBooleanFalse)
            logMessage("[SwitcherModel] Set minimized=false result: \(setResult.rawValue)")
            let raiseResult = AXUIElementPerformAction(win.axElement, kAXRaiseAction as CFString)
            logMessage("[SwitcherModel] Raise result: \(raiseResult.rawValue)")
            // Give the window a beat to come back, then re‑activate the app so
            // it jumps to the front (and to its Space if needed).
            if let app = app {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    app.activate(options: [.activateAllWindows, .activateIgnoringOtherApps])
                    logMessage("[SwitcherModel] Re‑activated \(win.appName) after restore")
                }
            }
        } else {
            AXUIElementPerformAction(win.axElement, kAXRaiseAction as CFString)
        }
        SwitcherWindowController.shared.window?.close()
    }
}
