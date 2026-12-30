// FreeTab - a Cmd-Tab-style window switcher for macOS.
// Copyright (C) 2026 Chip Shabazian
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it is useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program.  If not, see <https://www.gnu.org/licenses/>.

import Foundation
import ServiceManagement

/// Registers FreeTab as a login item so it starts automatically at login.
///
/// Uses `SMAppService.mainApp` (macOS 13+), the modern replacement for login
/// items and launch agents. Registration is tied to the app's code signature,
/// so builds signed with a stable identity keep their login-item entry.
enum LaunchAtLogin {
    /// Whether FreeTab is currently registered as a login item.
    static var isEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    /// Registers (true) or unregisters (false) FreeTab as a login item.
    /// Both operations are idempotent — calling them when already in the
    /// requested state is a no-op.
    static func setEnabled(_ enabled: Bool) {
        do {
            if enabled {
                if SMAppService.mainApp.status != .enabled {
                    try SMAppService.mainApp.register()
                    logMessage("[LaunchAtLogin] Registered as login item")
                }
            } else {
                if SMAppService.mainApp.status == .enabled {
                    try SMAppService.mainApp.unregister()
                    logMessage("[LaunchAtLogin] Unregistered from login items")
                }
            }
        } catch {
            logMessage("[LaunchAtLogin] Failed to \(enabled ? "register" : "unregister"): \(error.localizedDescription)")
        }
    }
}