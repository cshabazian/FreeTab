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

// ShortcutRegistry.swift
import AppKit
import SwiftUI
import Carbon

// Simple representation of a keyboard shortcut.
struct KeyCombo: Hashable {
    var keyCode: UInt16
    var modifiers: NSEvent.ModifierFlags

    // Manual Hashable conformance because ModifierFlags may not be directly hashable in this context.
    func hash(into hasher: inout Hasher) {
        hasher.combine(keyCode)
        hasher.combine(modifiers.rawValue)
    }

    static func == (lhs: KeyCombo, rhs: KeyCombo) -> Bool {
        return lhs.keyCode == rhs.keyCode && lhs.modifiers == rhs.modifiers
    }
}

// Configuration for a registered shortcut.
struct ShortcutConfig {
    enum Mode {
        case instant   // Trigger immediately when pressed.
        case persistent // Remains active while the app runs.
    }
    var mode: Mode
}

// Registry that stores shortcuts and registers them with the system using Carbon APIs.
final class ShortcutRegistry {
    static let shared = ShortcutRegistry()
    private init() {
        // Install a global hot‑key event handler once.
        var eventSpec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { (nextHandler, theEvent, userData) -> OSStatus in
            var hkID = EventHotKeyID()
            let status = GetEventParameter(theEvent, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size, nil, &hkID)
            if status == noErr {
                ShortcutRegistry.shared.handleHotKey(id: hkID.id)
            }
            return noErr
        }, 1, &eventSpec, nil, nil)
        // Log that the hot‑key handler was installed.
        logMessage("[ShortcutRegistry] Global hot‑key handler installed")
    }

    // Store the mapping from an identifier to the hot‑key reference so we can keep it alive.
    private var hotKeyRefs: [UInt32: EventHotKeyRef] = [:]
    private var nextID: UInt32 = 1
    private var storage: [KeyCombo: ShortcutConfig] = [:]

    func register(_ combo: KeyCombo, config: ShortcutConfig) {
        // Convert NSEvent.ModifierFlags to Carbon modifier constants.
        var carbonModifiers: UInt32 = 0
        if combo.modifiers.contains(.command) { carbonModifiers |= UInt32(cmdKey) }
        if combo.modifiers.contains(.option)  { carbonModifiers |= UInt32(optionKey) }
        if combo.modifiers.contains(.control) { carbonModifiers |= UInt32(controlKey) }
        if combo.modifiers.contains(.shift)   { carbonModifiers |= UInt32(shiftKey) }

        var hotKeyRef: EventHotKeyRef?
        let signature: OSType = OSType(0x46544241) // 'FTAB'
        let hkID = EventHotKeyID(signature: signature, id: nextID)
        let status = RegisterEventHotKey(UInt32(combo.keyCode), carbonModifiers, hkID, GetApplicationEventTarget(), 0, &hotKeyRef)
        if status == noErr, let ref = hotKeyRef {
            hotKeyRefs[nextID] = ref
            logMessage("[ShortcutRegistry] Registered hot‑key id=\(nextID) keyCode=\(combo.keyCode) modifiers=\(combo.modifiers)")
        } else {
            logMessage("[ShortcutRegistry] Failed to register hot‑key id=\(nextID) status=\(status)")
        }
        // Keep the combo/config for possible future queries.
        storage[combo] = config
        nextID += 1
    }

    func config(for combo: KeyCombo) -> ShortcutConfig? {
        return storage[combo]
    }

    private func handleHotKey(id: UInt32) {
        // The Carbon hot‑key can only fire while Option is held, so this is the
        // authoritative "Option is down" signal for confirm‑on‑release.
        EventTapManager.shared.noteHotKeyTriggered()

        // If the switcher is already open, Option‑Tab cycles the selection.
        // (Carbon delivers the hot‑key reliably; the Tab keystroke itself is
        // consumed by the hot‑key mechanism, so we cycle here.)
        if let win = SwitcherWindowController.shared.window, win.isVisible {
            logMessage("[ShortcutRegistry] Hot‑key while visible → advancing selection")
            SwitcherModel.shared.advanceSelection()
            return
        }
        logMessage("[ShortcutRegistry] Hot‑key triggered id=\(id)")
        // Activate the app so the window can become key and receive events.
        NSApp.activate(ignoringOtherApps: true)
        // Load the window list explicitly so it is never dependent on SwiftUI's
        // onAppear timing, and start the local event monitor for cycling.
        SwitcherModel.shared.loadWindows()
        EventTapManager.shared.start()
        SwitcherWindowController.shared.showWindow(nil)
        if let win = SwitcherWindowController.shared.window {
            win.makeKeyAndOrderFront(nil)
            win.orderFrontRegardless()
            logMessage("[ShortcutRegistry] Switcher window visible=\(win.isVisible) frame=\(NSStringFromRect(win.frame))")
        } else {
            logMessage("[ShortcutRegistry] Switcher window is nil")
        }
    }
}
