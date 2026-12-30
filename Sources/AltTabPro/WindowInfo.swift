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

struct WindowInfo: Identifiable, Equatable {
    /// Unique identity for the list (stable across loads). CG window numbers are
    /// reused/absent for minimized windows, so they can't be the identity alone.
    let id: String
    /// CG window number used for thumbnail capture. 0 means "no CG window"
    /// (minimized window or app‑level entry) → placeholder icon is shown.
    let windowID: CGWindowID
    let pid: pid_t
    let title: String
    let appName: String
    let bundleID: String
    let isMinimized: Bool
    let isHidden: Bool
    let screen: NSScreen?
    let axElement: AXUIElement
    let isOnScreen: Bool
    /// The owning application's icon (requires no special permission, unlike
    /// window thumbnail capture which needs Screen Recording).
    let icon: NSImage?
}

extension WindowInfo {
    static func == (lhs: WindowInfo, rhs: WindowInfo) -> Bool {
        return lhs.id == rhs.id
    }
}