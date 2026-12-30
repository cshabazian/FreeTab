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

import SwiftUI
import AppKit
import ApplicationServices

@main
struct AltTabProApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate

    var body: some Scene {
        // Menu‑bar‑only app: no windows and no Dock icon at launch.
        // The status item offers Settings and Quit.
        MenuBarExtra {
            Button("Settings…") {
                delegate.openSettings()
            }
            Divider()
            Button("Quit FreeTab") {
                NSApp.terminate(nil)
            }
        } label: {
            if let icon = AppDelegate.menuBarIcon() {
                Image(nsImage: icon)
            } else {
                Image(systemName: "macwindow")
            }
        }
        .menuBarExtraStyle(.menu)
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    private var settingsWindow: NSWindow?

    /// Loads the FreeTab icon from the app bundle for the menu bar.
    static func menuBarIcon() -> NSImage? {
        if let url = Bundle.main.url(forResource: "FreeTab", withExtension: "png"),
           let img = NSImage(contentsOf: url) {
            img.size = NSSize(width: 18, height: 18)
            return img
        }
        return nil
    }

    func applicationWillFinishLaunching(_ notification: Notification) {
        // Single‑instance guard: if another copy of this executable is already
        // running, exit immediately. Two instances would each register the
        // Option‑Tab hot‑key and open duplicate switcher windows.
        let currentPID = ProcessInfo.processInfo.processIdentifier
        let currentPath = Bundle.main.executableURL?.standardizedFileURL
        let other = NSWorkspace.shared.runningApplications.first { app in
            app.processIdentifier != currentPID &&
            app.executableURL?.standardizedFileURL == currentPath
        }
        if let other = other {
            logMessage("[App] Another instance (PID \(other.processIdentifier)) is already running — exiting this one")
            NSApp.terminate(nil)
            return
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Background agent: no Dock icon, no windows at launch. The switcher
        // still becomes key when shown via NSApp.activate in the hot‑key handler.
        NSApp.setActivationPolicy(.accessory)
        // Accessibility permission: only prompt when we are genuinely not
        // trusted. Prompting unconditionally on every launch re‑shows the
        // system dialog even after the user already granted access.
        if AXIsProcessTrusted() {
            logMessage("[App] Accessibility permission already granted")
        } else {
            logMessage("[App] Accessibility permission missing — requesting it")
            let options = [kAXTrustedCheckOptionPrompt.takeRetainedValue() as String: true] as CFDictionary
            let _ = AXIsProcessTrustedWithOptions(options)
        }
        // Register the configured hot‑key (default: Option‑Tab).
        ShortcutRegistry.shared.register(PreferencesManager.shared.hotKeyCombo,
                                         config: ShortcutConfig(mode: .instant))
        // Keep the login-item registration in sync with the preference. This
        // also performs the automatic first-launch registration (the
        // preference defaults to on), and is idempotent on later launches.
        LaunchAtLogin.setEnabled(PreferencesManager.shared.launchAtLogin)
        logMessage("[App] FreeTab running in the menu bar (accessory mode)")
    }

    /// Opens (or re‑focuses) the Settings window from the menu‑bar menu.
    func openSettings() {
        NSApp.activate(ignoringOtherApps: true)
        if settingsWindow == nil {
            let hosting = NSHostingController(rootView: PreferencesView())
            let win = NSWindow(contentViewController: hosting)
            win.styleMask = [.titled, .closable]
            win.title = "FreeTab Settings"
            win.isRestorable = false // never auto‑reopen at launch
            settingsWindow = win
        }
        settingsWindow?.center()
        settingsWindow?.makeKeyAndOrderFront(nil)
    }
}