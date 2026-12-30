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

func logMessage(_ message: String) {
    // Append the log message to the shared switcher log file. On the
    // developer machine the log lives next to the deployed app; elsewhere it
    // falls back to a temporary file so logging never fails noisily.
    let devPath = "/Users/cshabazian/FreeTabApp/switcher_log.txt"
    let logPath: String
    if FileManager.default.fileExists(atPath: (devPath as NSString).deletingLastPathComponent) {
        logPath = devPath
    } else {
        logPath = (NSTemporaryDirectory() as NSString).appendingPathComponent("freetab_switcher_log.txt")
    }
    let data = (message + "\n").data(using: .utf8)!
    let url = URL(fileURLWithPath: logPath)
    if FileManager.default.fileExists(atPath: logPath) {
        if let handle = try? FileHandle(forWritingTo: url) {
            handle.seekToEndOfFile()
            handle.write(data)
            try? handle.close()
        }
    } else {
        try? data.write(to: url)
    }
    // Also print to console for debugging.
    print(message)
}
