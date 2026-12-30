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
import SwiftUI
import AppKit
import ApplicationServices

class SwitcherWindowController: NSWindowController {
    static let shared = SwitcherWindowController()
    private init() {
        let content = SwitcherView()
        let hosting = NSHostingView(rootView: content)
        // Determine a suitable window size based on screen dimensions
        let screenFrame = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 800, height: 600)
        let winWidth = min(800, screenFrame.width * 0.8)
        let winHeight = min(600, screenFrame.height * 0.8)
        let win = NSWindow(contentRect: NSRect(x: 0, y: 0, width: winWidth, height: winHeight),
                          styleMask: [.titled, .fullSizeContentView, .closable, .utilityWindow, .resizable],
                          backing: .buffered,
                          defer: false)
        win.isOpaque = true
        win.backgroundColor = NSColor.windowBackgroundColor
        win.level = .floating
        win.isRestorable = false // never auto‑reopen at launch
        win.center()
        win.contentView = hosting
        super.init(window: win)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}

struct SwitcherView: View {
    @ObservedObject private var prefs = PreferencesManager.shared
    @State private var query: String = ""
    @ObservedObject private var model = SwitcherModel.shared
    var body: some View {
        VStack {
            // Search bar
            TextField("Search…", text: $query)
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .padding()
                .onChange(of: query) { newQuery in
                    if newQuery.isEmpty {
                        model.loadWindows()
                    } else {
                        model.windows = SearchEngine.filter(windows: model.windows, query: newQuery)
                    }
                }

            // Style picker
            Picker("Style", selection: $prefs.style) {
                ForEach(PreferencesManager.Style.allCases) { s in
                    Text(s.displayName).tag(s)
                }
            }
            .pickerStyle(SegmentedPickerStyle())
            .padding(.horizontal)

            // Window list
            ScrollViewReader { proxy in
                ScrollView {
                    if prefs.style == .grid {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 200))]) {
                            ForEach(model.windows) { win in
                                VStack {
                                    PreviewView(icon: win.icon)
                                        .frame(height: 60)
                                    Text(win.title.isEmpty ? win.appName : win.title)
                                        .lineLimit(1)
                                        .font(.caption)
                                }
                                .padding(4)
                                .background(model.selected?.id == win.id ? Color.accentColor.opacity(0.2) : Color.clear)
                                .cornerRadius(6)
                                .id(win.id)
                                .onTapGesture {
                                    model.selected = win
                                    model.confirmSelection(win)
                                }
                            }
                        }
                        .padding()
                    } else {
                        LazyVStack(alignment: .leading, spacing: 8) {
                            ForEach(model.windows) { win in
                                HStack {
                                    PreviewView(icon: win.icon)
                                        .frame(width: 60, height: 40)
                                    VStack(alignment: .leading) {
                                        // Window title is the primary label — the
                                        // icon identifies the app. App name only
                                        // appears for entries with no window title
                                        // (e.g., app‑level entries).
                                        Text(win.title.isEmpty ? win.appName : win.title)
                                            .font(.headline)
                                            .lineLimit(1)
                                            .truncationMode(.tail)
                                        if win.title.isEmpty {
                                            Text(win.appName)
                                                .font(.subheadline)
                                                .foregroundColor(.secondary)
                                        }
                                    }
                                    Spacer()
                                }
                                .padding(4)
                                .background(model.selected?.id == win.id ? Color.accentColor.opacity(0.2) : Color.clear)
                                .cornerRadius(6)
                                .id(win.id)
                                .onTapGesture {
                                    model.selected = win
                                    model.confirmSelection(win)
                                }
                            }
                        }
                        .padding()
                    }
                }
                .onChange(of: model.selected?.id) { id in
                    if let id = id {
                        withAnimation {
                            proxy.scrollTo(id, anchor: .center)
                        }
                    }
                }
            }
        }
        .frame(minWidth: 600, minHeight: 400)
        .background(Color(NSColor.windowBackgroundColor))
        .onAppear {
            // Windows are already loaded by the hot‑key handler before the window
            // is shown; just make sure the local monitor is running.
            EventTapManager.shared.start()
        }
        .onDisappear {
            EventTapManager.shared.stop()
        }

    }
}
