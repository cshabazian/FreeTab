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

import Cocoa
import Carbon
import ApplicationServices

final class WindowProvider {
    static let shared = WindowProvider()
    private init() {}

    /// Cmd‑Tab‑equivalent listing:
    ///  • Every regular running app appears (same set Cmd‑Tab shows), except this app.
    ///  • Apps with multiple windows list EACH window as its own entry, including
    ///    minimized windows and windows of hidden (Cmd‑H) apps.
    ///  • Apps with no windows get a single app‑level entry (windowID == 0) that
    ///    simply activates the app, matching Cmd‑Tab behavior.
    func fetchWindows() -> [WindowInfo] {
        let myBundleID = Bundle.main.bundleIdentifier ?? ""
        let cgOptions: CGWindowListOption = [.excludeDesktopElements, .optionAll]
        let cgList = (CGWindowListCopyWindowInfo(cgOptions, kCGNullWindowID) as? [[String: Any]]) ?? []
        logMessage("[WindowProvider] fetchWindows: AXIsProcessTrusted=\(AXIsProcessTrusted()) cgWindows=\(cgList.count)")

        // Group CG windows by owning pid, normal window layer only.
        var cgByPID: [pid_t: [[String: Any]]] = [:]
        for dict in cgList {
            guard let pid = dict[kCGWindowOwnerPID as String] as? pid_t,
                  let layer = dict[kCGWindowLayer as String] as? Int, layer == 0 else { continue }
            cgByPID[pid, default: []].append(dict)
        }

        var results: [WindowInfo] = []
        let apps = NSWorkspace.shared.runningApplications.filter {
            $0.activationPolicy == .regular && ($0.bundleIdentifier ?? "") != myBundleID
        }

        for app in apps {
            let pid = app.processIdentifier
            let appName = app.localizedName ?? "Unknown"
            let bundleID = app.bundleIdentifier ?? ""
            let appHidden = app.isHidden
            let axApp = AXUIElementCreateApplication(pid)

            // All windows known to Accessibility — this includes minimized windows
            // and windows belonging to hidden apps, which CGWindowList may omit.
            var axWindows: [AXUIElement] = []
            var axValue: CFTypeRef?
            AXUIElementCopyAttributeValue(axApp, kAXWindowsAttribute as CFString, &axValue)
            if let arr = axValue as? [AXUIElement] { axWindows = arr }

            let cgWindows = cgByPID[pid] ?? []

            // 1) One entry per CG window (has a real window number → thumbnail works).
            for dict in cgWindows {
                guard let id = dict[kCGWindowNumber as String] as? CGWindowID else { continue }
                // Skip tiny helper windows (service UIs, badges, etc.).
                if let b = dict[kCGWindowBounds as String] as? [String: CGFloat],
                   let w = b["Width"], let h = b["Height"], w < 100 || h < 50 { continue }

                let cgTitle = (dict[kCGWindowName as String] as? String) ?? ""
                let onScreen = dict["kCGWindowIsOnscreen"] as? Bool ?? false

                // Find the matching AX window: by title first, then by geometry
                // (CG titles are empty without Screen Recording permission, so
                // geometry matching is what usually finds the pair).
                var axWin: AXUIElement?
                if !cgTitle.isEmpty {
                    axWin = axWindows.first { axTitle($0) == cgTitle }
                }
                if axWin == nil,
                   let b = dict[kCGWindowBounds as String] as? [String: CGFloat],
                   let x = b["X"], let y = b["Y"], let w = b["Width"], let h = b["Height"] {
                    axWin = axWindows.first { candidate in
                        guard let g = axGeometry(candidate) else { return false }
                        return abs(g.origin.x - x) < 3 && abs(g.origin.y - y) < 3 &&
                               abs(g.size.width - w) < 3 && abs(g.size.height - h) < 3
                    }
                }

                var minimized = false
                if let axWin = axWin {
                    var val: AnyObject?
                    AXUIElementCopyAttributeValue(axWin, kAXMinimizedAttribute as CFString, &val)
                    minimized = (val as? Bool) ?? false
                }

                // Title: prefer the AX title — it needs no special permission,
                // unlike CGWindowList names which are blank without Screen Recording.
                let axT = axWin.map { axTitle($0) } ?? ""
                let title = !axT.isEmpty ? axT : cgTitle

                results.append(WindowInfo(id: "cg-\(id)",
                                          windowID: id,
                                          pid: pid,
                                          title: title,
                                          appName: appName,
                                          bundleID: bundleID,
                                          isMinimized: minimized,
                                          isHidden: appHidden,
                                          screen: nil,
                                          axElement: axWin ?? axApp,
                                          isOnScreen: onScreen,
                                          icon: app.icon))
            }

            // 2) Minimized AX windows that CGWindowList did not report.
            for axWin in axWindows {
                var val: AnyObject?
                AXUIElementCopyAttributeValue(axWin, kAXMinimizedAttribute as CFString, &val)
                guard (val as? Bool) == true else { continue }
                let title = axTitle(axWin)
                // Skip if a CG entry with the same title already covers this window.
                let duplicated = cgWindows.contains {
                    (($0[kCGWindowName as String] as? String) ?? "") == title && !title.isEmpty
                }
                guard !duplicated else { continue }
                results.append(WindowInfo(id: "ax-min-\(pid)-\(title)",
                                          windowID: 0,
                                          pid: pid,
                                          title: title,
                                          appName: appName,
                                          bundleID: bundleID,
                                          isMinimized: true,
                                          isHidden: appHidden,
                                          screen: nil,
                                          axElement: axWin,
                                          isOnScreen: false,
                                          icon: app.icon))
            }

            // 3) App with no windows at all → app‑level entry (Cmd‑Tab shows it too).
            if cgWindows.isEmpty && axWindows.isEmpty {
                results.append(WindowInfo(id: "app-\(bundleID)",
                                          windowID: 0,
                                          pid: pid,
                                          title: "",
                                          appName: appName,
                                          bundleID: bundleID,
                                          isMinimized: false,
                                          isHidden: appHidden,
                                          screen: nil,
                                          axElement: axApp,
                                          isOnScreen: false,
                                          icon: app.icon))
            }
        }
        return results
    }

    private func axTitle(_ element: AXUIElement) -> String {
        var val: AnyObject?
        AXUIElementCopyAttributeValue(element, kAXTitleAttribute as CFString, &val)
        return (val as? String) ?? ""
    }

    /// Position and size of an AX window in global (top‑left origin) coordinates,
    /// used to pair AX windows with CGWindowList entries when titles are missing.
    private func axGeometry(_ element: AXUIElement) -> (origin: CGPoint, size: CGSize)? {
        var posVal: AnyObject?
        var sizeVal: AnyObject?
        AXUIElementCopyAttributeValue(element, kAXPositionAttribute as CFString, &posVal)
        AXUIElementCopyAttributeValue(element, kAXSizeAttribute as CFString, &sizeVal)
        var origin = CGPoint.zero
        var size = CGSize.zero
        if let posVal = posVal, CFGetTypeID(posVal) == AXValueGetTypeID() {
            AXValueGetValue(posVal as! AXValue, .cgPoint, &origin)
        } else {
            return nil
        }
        if let sizeVal = sizeVal, CFGetTypeID(sizeVal) == AXValueGetTypeID() {
            AXValueGetValue(sizeVal as! AXValue, .cgSize, &size)
        }
        return (origin, size)
    }
}