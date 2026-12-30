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

struct SearchEngine {
    /// Returns the subset of `windows` whose title or app name contains the query (case‑insensitive).
    static func filter(windows: [WindowInfo], query: String) -> [WindowInfo] {
        let lower = query.lowercased()
        return windows.filter { win in
            win.title.lowercased().contains(lower) || win.appName.lowercased().contains(lower)
        }
    }
}
