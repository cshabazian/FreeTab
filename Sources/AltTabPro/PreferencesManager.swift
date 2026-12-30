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
import AppKit
import Combine

/// Simple persistence for user preferences using UserDefaults.
/// Observable so the Settings and Switcher windows update live when a
/// preference changes (e.g., switching list/grid style).
final class PreferencesManager: ObservableObject {
    static let shared = PreferencesManager()
    private let defaults = UserDefaults.standard

    private enum Key: String {
        case hotKeyModifiers
        case hotKeyCode
        case style // "grid" or "list"
        case excludedBundleIDs // [String]
        case launchAtLogin // Bool
    }

    // MARK: - Hot‑key (default: Option‑Tab — the combo actually registered)
    @Published var hotKeyCombo: KeyCombo {
        didSet {
            defaults.set(Int(hotKeyCombo.keyCode), forKey: Key.hotKeyCode.rawValue)
            defaults.set(Int(hotKeyCombo.modifiers.rawValue), forKey: Key.hotKeyModifiers.rawValue)
        }
    }

    // MARK: - Style
    enum Style: String, CaseIterable, Identifiable {
        case grid
        case list
        var id: String { rawValue }
        var displayName: String { rawValue.capitalized }
    }
    @Published var style: Style {
        didSet { defaults.set(style.rawValue, forKey: Key.style.rawValue) }
    }

    // MARK: - Exception filter
    @Published var excludedBundleIDs: [String] {
        didSet { defaults.set(excludedBundleIDs, forKey: Key.excludedBundleIDs.rawValue) }
    }

    // MARK: - Launch at login (default: on)
    @Published var launchAtLogin: Bool {
        didSet {
            defaults.set(launchAtLogin, forKey: Key.launchAtLogin.rawValue)
            LaunchAtLogin.setEnabled(launchAtLogin)
        }
    }

    private init() {
        let code = defaults.integer(forKey: Key.hotKeyCode.rawValue)
        let modsRaw = defaults.integer(forKey: Key.hotKeyModifiers.rawValue)
        _hotKeyCombo = Published(initialValue: KeyCombo(
            keyCode: code == 0 ? 48 : UInt16(code), // 48 = Tab
            modifiers: modsRaw == 0 ? NSEvent.ModifierFlags.option
                                    : NSEvent.ModifierFlags(rawValue: UInt(modsRaw))))
        _style = Published(initialValue: Style(rawValue: defaults.string(forKey: Key.style.rawValue) ?? "list") ?? .list)
        _excludedBundleIDs = Published(initialValue: defaults.stringArray(forKey: Key.excludedBundleIDs.rawValue) ?? [])
        // Launch at login defaults to ON for first-time users; only an
        // explicit earlier "off" keeps it disabled.
        let launchDefault = defaults.object(forKey: Key.launchAtLogin.rawValue) == nil
        _launchAtLogin = Published(initialValue: launchDefault ? true : defaults.bool(forKey: Key.launchAtLogin.rawValue))
    }

    func addExcluded(bundleID: String) {
        if !excludedBundleIDs.contains(bundleID) { excludedBundleIDs.append(bundleID) }
    }
    func removeExcluded(bundleID: String) {
        excludedBundleIDs.removeAll { $0 == bundleID }
    }
}