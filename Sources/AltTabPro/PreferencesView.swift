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

struct PreferencesView: View {
    @ObservedObject private var prefs = PreferencesManager.shared

    /// Regular running apps — the same set the switcher (and Cmd‑Tab) shows —
    /// excluding FreeTab itself, sorted alphabetically.
    private var runningApps: [NSRunningApplication] {
        let myBundleID = Bundle.main.bundleIdentifier ?? ""
        return NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular && ($0.bundleIdentifier ?? "") != myBundleID }
            .sorted { ($0.localizedName ?? "") < ($1.localizedName ?? "") }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Hot‑key configuration (read‑only for now, but editable could be added)
            GroupBox(label: Text("Hot‑key")) {
                HStack {
                    Text("Current combo:")
                    Text(hotKeyDescription(combo: prefs.hotKeyCombo))
                        .fontWeight(.semibold)
                }
                .padding(.vertical, 4)
            }

            // Style picker — changes apply to the switcher immediately.
            GroupBox(label: Text("Switcher style")) {
                Picker("Style", selection: $prefs.style) {
                    ForEach(PreferencesManager.Style.allCases) { style in
                        Text(style.displayName).tag(style)
                    }
                }
                .pickerStyle(RadioGroupPickerStyle())
                .padding(.vertical, 4)
            }

            // Launch at login — registers FreeTab as a login item so it
            // starts automatically after reboot/logout.
            GroupBox(label: Text("Startup")) {
                Toggle("Launch FreeTab at login", isOn: $prefs.launchAtLogin)
                    .padding(.vertical, 2)
            }

            // Excluded applications — pick from the running apps, like the switcher list.
            GroupBox(label: Text("Excluded applications")) {
                VStack(alignment: .leading, spacing: 8) {
                    if prefs.excludedBundleIDs.isEmpty {
                        Text("No applications excluded.")
                            .foregroundColor(.secondary)
                            .padding(.vertical, 2)
                    } else {
                        ForEach(prefs.excludedBundleIDs, id: \.self) { id in
                            HStack {
                                Text(appName(for: id))
                                Spacer()
                                Button(action: { prefs.removeExcluded(bundleID: id) }) {
                                    Image(systemName: "minus.circle")
                                }
                                .buttonStyle(BorderlessButtonStyle())
                                .help("Stop excluding \(appName(for: id))")
                            }
                        }
                        Divider()
                    }

                    List {
                        ForEach(runningApps, id: \.processIdentifier) { app in
                            HStack(spacing: 8) {
                                if let icon = app.icon {
                                    Image(nsImage: icon)
                                        .resizable()
                                        .frame(width: 20, height: 20)
                                }
                                Text(app.localizedName ?? "Unknown")
                                Spacer()
                                if let bid = app.bundleIdentifier,
                                   prefs.excludedBundleIDs.contains(bid) {
                                    Text("Excluded")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                } else if let bid = app.bundleIdentifier {
                                    Button("Exclude") {
                                        prefs.addExcluded(bundleID: bid)
                                    }
                                }
                            }
                        }
                    }
                }
                .frame(minHeight: 250)
            }

            // Version display
            GroupBox(label: Text("About")) {
                Text("Version: 0.7.27")
            }
        }
        .padding()
        .frame(width: 460)
    }

    /// Resolves a bundle ID to a friendly name (running app's display name,
    /// or the raw ID when the app isn't running).
    private func appName(for bundleID: String) -> String {
        if let app = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).first {
            return app.localizedName ?? bundleID
        }
        return bundleID
    }

    private func hotKeyDescription(combo: KeyCombo) -> String {
        var parts: [String] = []
        if combo.modifiers.contains(.command) { parts.append("⌘") }
        if combo.modifiers.contains(.option)  { parts.append("⌥") }
        if combo.modifiers.contains(.shift)   { parts.append("⇧") }
        if combo.modifiers.contains(.control) { parts.append("⌃") }
        parts.append(keyCodeToString(combo.keyCode))
        return parts.joined()
    }

    private func keyCodeToString(_ code: UInt16) -> String {
        switch code {
        case 36: return "Return"
        case 48: return "Tab"
        case 49: return "Space"
        case 51: return "Delete"
        case 53: return "Escape"
        default: return "Key \(code)"
        }
    }
}