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

struct AutoSizer {
    /// Compute a thumbnail size that fits `count` windows inside a given max width.
    static func thumbnailSize(forCount count: Int, maxWidth: CGFloat = 800) -> CGSize {
        guard count > 0 else { return CGSize(width: 0, height: 0) }
        // Aim for a grid of roughly square cells.
        let columns = Int(ceil(sqrt(Double(count))))
        let spacing: CGFloat = 8
        let totalSpacing = spacing * CGFloat(columns + 1)
        let cellWidth = (maxWidth - totalSpacing) / CGFloat(columns)
        return CGSize(width: cellWidth, height: cellWidth * 0.75) // 4:3 aspect ratio
    }
}
