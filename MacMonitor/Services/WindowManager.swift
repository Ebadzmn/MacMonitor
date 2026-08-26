//
//  WindowManager.swift
//  MacMonitor
//
//  Unified Multi-App Window Discovery & Activation Engine
//  Handles Xcode, Antigravity, VS Code, Brave, Chrome, Finder, and all macOS GUI Apps.
//

import AppKit
import CoreGraphics
import ApplicationServices

public final class WindowManager {
    public static let shared = WindowManager()

    private init() {}

    // MARK: - Enumerate All Active Windows Across All Applications

    public func fetchAllActiveWindows(includeMinimized: Bool = true) -> [WindowItem] {
        var items: [WindowItem] = []
        var seenKeys: Set<String> = []

        let runningApps = NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular }
        let sortedApps = MRUManager.shared.sortMRU(applications: runningApps)
        let dockMinimized = includeMinimized ? queryDockMinimizedWindows() : []

        for app in sortedApps {
            let pid = app.processIdentifier
            let appName = app.localizedName ?? "Application"
            let bundleID = app.bundleIdentifier ?? ""
            let icon = ApplicationIconCache.shared.icon(for: app)

            // 1. Specialized Xcode Discovery
            if bundleID == "com.apple.dt.Xcode" {
                let xcodeWins = fetchXcodeProjects(for: app, icon: icon)
                for win in xcodeWins {
                    let key = "\(bundleID)-\(win.projectName)"
                    if !seenKeys.contains(key) {
                        items.append(win)
                        seenKeys.insert(key)
                    }
                }
                continue
            }

            // 2. Specialized Brave / Chrome Discovery
            if bundleID == "com.brave.Browser" || bundleID == "com.google.Chrome" {
                let browserWins = fetchBrowserWindows(for: app, icon: icon)
                for win in browserWins {
                    let key = "\(bundleID)-\(win.title)"
                    if !seenKeys.contains(key) {
                        items.append(win)
                        seenKeys.insert(key)
                    }
                }
                continue
            }

            // 3. Standard AXUIElement Enumeration (Antigravity, VS Code, Cursor, Finder, etc.)
            let appEl = AXUIElementCreateApplication(pid)
            AXUIElementSetAttributeValue(appEl, "AXEnhancedUserInterface" as CFString, kCFBooleanTrue)

            var wRef: CFTypeRef?
            let axRes = AXUIElementCopyAttributeValue(appEl, kAXWindowsAttribute as CFString, &wRef)
            let axWindows = (axRes == .success) ? ((wRef as? [AXUIElement]) ?? []) : []

            var appFoundCount = 0
            for (idx, w) in axWindows.enumerated() {
                var subroleRef: CFTypeRef?
                AXUIElementCopyAttributeValue(w, kAXSubroleAttribute as CFString, &subroleRef)
                let subrole = (subroleRef as? String) ?? ""
                if subrole == "AXFloatingWindow" || subrole == "AXSystemFloatingWindow" {
                    continue
                }

                var titleRef: CFTypeRef?
                AXUIElementCopyAttributeValue(w, kAXTitleAttribute as CFString, &titleRef)
                let rawTitle = (titleRef as? String) ?? ""

                var minRef: CFTypeRef?
                var isMin = false
                if AXUIElementCopyAttributeValue(w, kAXMinimizedAttribute as CFString, &minRef) == .success,
                   let b = minRef as? Bool {
                    isMin = b
                }

                if isMin && !includeMinimized { continue }

                var isFullScreen = false
                var fullScreenRef: CFTypeRef?
                if AXUIElementCopyAttributeValue(w, "AXFullScreen" as CFString, &fullScreenRef) == .success,
                   let fs = fullScreenRef as? Bool {
                    isFullScreen = fs
                }

                if !rawTitle.isEmpty {
                    appFoundCount += 1
                    let parsed = WindowTitleResolver.shared.resolve(title: rawTitle, appName: appName, bundleID: bundleID)
                    let key = "\(bundleID)-\(rawTitle)"

                    if !seenKeys.contains(key) {
                        let winItem = WindowItem(
                            id: "\(pid)-ax-\(idx)-\(rawTitle)",
                            appName: appName,
                            bundleIdentifier: bundleID,
                            processIdentifier: pid,
                            icon: icon,
                            title: rawTitle,
                            projectName: parsed.projectName,
                            subtitle: parsed.subtitle.isEmpty ? appName : parsed.subtitle,
                            isMinimized: isMin,
                            isFullScreen: isFullScreen,
                            bounds: .zero,
                            windowIndex: items.count + 1,
                            axElement: w,
                            dockElement: nil,
                            runningApplication: app
                        )
                        items.append(winItem)
                        seenKeys.insert(key)
                    }
                }
            }

            // 4. Check Dock Minimized items
            if includeMinimized {
                for (dockIdx, dock) in dockMinimized.enumerated() {
                    if matchesDockTitleToApp(dockTitle: dock.title, appName: appName, bundleID: bundleID) {
                        let parsed = WindowTitleResolver.shared.resolve(title: dock.title, appName: appName, bundleID: bundleID)
                        let key = "\(bundleID)-\(dock.title)"

                        if !seenKeys.contains(key) {
                            appFoundCount += 1
                            let winItem = WindowItem(
                                id: "\(pid)-dock-\(dockIdx)-\(dock.title)",
                                appName: appName,
                                bundleIdentifier: bundleID,
                                processIdentifier: pid,
                                icon: icon,
                                title: dock.title,
                                projectName: parsed.projectName,
                                subtitle: parsed.subtitle.isEmpty ? "\(appName) · Minimized" : parsed.subtitle,
                                isMinimized: true,
                                isFullScreen: false,
                                bounds: .zero,
                                windowIndex: items.count + 1,
                                axElement: nil,
                                dockElement: dock.element,
                                runningApplication: app
                            )
                            items.append(winItem)
                            seenKeys.insert(key)
                        }
                    }
                }
            }

            // 5. Default Fallback if 0 titled windows found
            if appFoundCount == 0 && !app.isHidden {
                let defaultKey = "\(bundleID)-default"
                if !seenKeys.contains(defaultKey) {
                    let defaultItem = WindowItem(
                        id: defaultKey,
                        appName: appName,
                        bundleIdentifier: bundleID,
                        processIdentifier: pid,
                        icon: icon,
                        title: appName,
                        projectName: appName,
                        subtitle: "Application",
                        isMinimized: app.isHidden,
                        isFullScreen: false,
                        bounds: .zero,
                        windowIndex: items.count + 1,
                        axElement: nil,
                        dockElement: nil,
                        runningApplication: app
                    )
                    items.append(defaultItem)
                    seenKeys.insert(defaultKey)
                }
            }
        }

        // Re-index sequentially 1...N
        for i in 0..<items.count {
            items[i].windowIndex = i + 1
        }

        return items
    }

    // MARK: - Browser Windows Discovery (Brave / Chrome)

    private func fetchBrowserWindows(for app: NSRunningApplication, icon: NSImage) -> [WindowItem] {
        var results: [WindowItem] = []
        var seen: Set<String> = []
        let pid = app.processIdentifier
        let appName = app.localizedName ?? "Browser"
        let bundleID = app.bundleIdentifier ?? "com.brave.Browser"
        let scriptName = (bundleID == "com.google.Chrome") ? "Google Chrome" : "Brave Browser"

        let script = """
        tell application "\(scriptName)"
            set winList to {}
            repeat with w in windows
                try
                    set end of winList to title of w
                end try
            end repeat
            return winList
        end tell
        """

        if let asScript = NSAppleScript(source: script) {
            var err: NSDictionary?
            let desc = asScript.executeAndReturnError(&err)
            if err == nil {
                for i in 1...desc.numberOfItems {
                    if let rawTitle = desc.atIndex(i)?.stringValue, !rawTitle.isEmpty {
                        if !seen.contains(rawTitle.lowercased()) {
                            let parsed = WindowTitleResolver.shared.resolve(title: rawTitle, appName: appName, bundleID: bundleID)
                            let item = WindowItem(
                                id: "\(pid)-browser-\(i)-\(rawTitle)",
                                appName: appName,
                                bundleIdentifier: bundleID,
                                processIdentifier: pid,
                                icon: icon,
                                title: rawTitle,
                                projectName: parsed.projectName,
                                subtitle: parsed.subtitle.isEmpty ? appName : parsed.subtitle,
                                isMinimized: false,
                                isFullScreen: false,
                                bounds: .zero,
                                windowIndex: results.count + 1,
                                axElement: nil,
                                dockElement: nil,
                                runningApplication: app
                            )
                            results.append(item)
                            seen.insert(rawTitle.lowercased())
                        }
                    }
                }
            }
        }

        // Fallback to AX if AppleScript returned 0
        if results.isEmpty {
            let appEl = AXUIElementCreateApplication(pid)
            var wRef: CFTypeRef?
            if AXUIElementCopyAttributeValue(appEl, kAXWindowsAttribute as CFString, &wRef) == .success,
               let axWins = wRef as? [AXUIElement] {
                for (idx, w) in axWins.enumerated() {
                    var tRef: CFTypeRef?
                    AXUIElementCopyAttributeValue(w, kAXTitleAttribute as CFString, &tRef)
                    let t = (tRef as? String) ?? ""
                    if !t.isEmpty && !seen.contains(t.lowercased()) {
                        let parsed = WindowTitleResolver.shared.resolve(title: t, appName: appName, bundleID: bundleID)
                        let item = WindowItem(
                            id: "\(pid)-axbrowser-\(idx)-\(t)",
                            appName: appName,
                            bundleIdentifier: bundleID,
                            processIdentifier: pid,
                            icon: icon,
                            title: t,
                            projectName: parsed.projectName,
                            subtitle: parsed.subtitle.isEmpty ? appName : parsed.subtitle,
                            isMinimized: false,
                            isFullScreen: false,
                            bounds: .zero,
                            windowIndex: results.count + 1,
                            axElement: w,
                            dockElement: nil,
                            runningApplication: app
                        )
                        results.append(item)
                        seen.insert(t.lowercased())
                    }
                }
            }
        }

        if results.isEmpty {
            let defaultItem = WindowItem(
                id: "\(pid)-browser-default",
                appName: appName,
                bundleIdentifier: bundleID,
                processIdentifier: pid,
                icon: icon,
                title: appName,
                projectName: appName,
                subtitle: "Application",
                isMinimized: false,
                isFullScreen: false,
                bounds: .zero,
                windowIndex: 1,
                axElement: nil,
                dockElement: nil,
                runningApplication: app
            )
            results.append(defaultItem)
        }

        return results
    }

    // MARK: - Xcode Project Discovery

    private func fetchXcodeProjects(for app: NSRunningApplication, icon: NSImage) -> [WindowItem] {
        var results: [WindowItem] = []
        var seen: Set<String> = []
        let pid = app.processIdentifier
        let appName = app.localizedName ?? "Xcode"

        let winScript = """
        tell application "Xcode"
            set winList to {}
            repeat with w in windows
                try
                    set winName to name of w
                    if winName is not "" and winName is not "Organizer" and winName is not "App Shortcuts Preview" then
                        set end of winList to winName
                    end if
                end try
            end repeat
            return winList
        end tell
        """

        if let asScript = NSAppleScript(source: winScript) {
            var err: NSDictionary?
            let desc = asScript.executeAndReturnError(&err)
            if err == nil {
                for i in 1...desc.numberOfItems {
                    if let rawTitle = desc.atIndex(i)?.stringValue, !rawTitle.isEmpty {
                        let parsed = WindowTitleResolver.shared.resolve(title: rawTitle, appName: "Xcode", bundleID: "com.apple.dt.Xcode")
                        if !seen.contains(parsed.projectName.lowercased()) {
                            let item = WindowItem(
                                id: "\(pid)-xcode-\(i)-\(rawTitle)",
                                appName: appName,
                                bundleIdentifier: "com.apple.dt.Xcode",
                                processIdentifier: pid,
                                icon: icon,
                                title: rawTitle,
                                projectName: parsed.projectName,
                                subtitle: parsed.subtitle.isEmpty ? "Xcode Project" : parsed.subtitle,
                                isMinimized: false,
                                isFullScreen: false,
                                bounds: .zero,
                                windowIndex: results.count + 1,
                                axElement: nil,
                                dockElement: nil,
                                runningApplication: app
                            )
                            results.append(item)
                            seen.insert(parsed.projectName.lowercased())
                        }
                    }
                }
            }
        }

        if results.isEmpty {
            let defaultItem = WindowItem(
                id: "\(pid)-xcode-default",
                appName: appName,
                bundleIdentifier: "com.apple.dt.Xcode",
                processIdentifier: pid,
                icon: icon,
                title: "Xcode",
                projectName: "Xcode",
                subtitle: "Application",
                isMinimized: false,
                isFullScreen: false,
                bounds: .zero,
                windowIndex: 1,
                axElement: nil,
                dockElement: nil,
                runningApplication: app
            )
            results.append(defaultItem)
        }

        return results
    }

    // MARK: - Dock Minimized Windows Discovery

    public func queryDockMinimizedWindows() -> [(title: String, element: AXUIElement)] {
        var results: [(title: String, element: AXUIElement)] = []

        guard let dockApp = NSWorkspace.shared.runningApplications.first(where: { $0.bundleIdentifier == "com.apple.dock" }) else {
            return results
        }

        let dockElement = AXUIElementCreateApplication(dockApp.processIdentifier)
        var childrenRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(dockElement, kAXChildrenAttribute as CFString, &childrenRef) == .success,
              let children = childrenRef as? [AXUIElement] else { return results }

        for child in children {
            var subRef: CFTypeRef?
            guard AXUIElementCopyAttributeValue(child, kAXChildrenAttribute as CFString, &subRef) == .success,
                  let subs = subRef as? [AXUIElement] else { continue }

            for sub in subs {
                var srRef: CFTypeRef?
                AXUIElementCopyAttributeValue(sub, kAXSubroleAttribute as CFString, &srRef)
                guard (srRef as? String) == "AXMinimizedWindowDockItem" else { continue }

                var tRef: CFTypeRef?
                AXUIElementCopyAttributeValue(sub, kAXTitleAttribute as CFString, &tRef)
                let title = (tRef as? String) ?? ""
                if !title.isEmpty {
                    results.append((title: title, element: sub))
                }
            }
        }

        return results
    }

    private func matchesDockTitleToApp(dockTitle: String, appName: String, bundleID: String) -> Bool {
        let lowTitle = dockTitle.lowercased()
        let lowApp = appName.lowercased()

        if lowTitle.hasSuffix(" - \(lowApp)") || lowTitle.hasSuffix("- \(lowApp)") { return true }
        if lowTitle.contains(" — ") && lowTitle.contains(lowApp) { return true }

        let bID = bundleID.lowercased()
        if bID.contains("brave") && lowTitle.contains("brave") { return true }
        if bID.contains("chrome") && lowTitle.contains("chrome") { return true }
        if bID.contains("firefox") && lowTitle.contains("firefox") { return true }

        if lowTitle.contains("—") {
            if bID.contains("vscode") || bID.contains("visualstudio") || bID.contains("cursor") || bID.contains("antigravity") {
                return true
            }
        }

        if lowTitle.contains(".swift") || lowTitle.contains(".xcodeproj") {
            if bID.contains("xcode") || bID.contains("antigravity") || bID.contains("vscode") { return true }
        }

        if lowTitle.contains(lowApp) { return true }

        return false
    }

    // MARK: - Guaranteed Universal Target Window Activation

    public func activateWindowItem(_ item: WindowItem) {
        let pid = item.processIdentifier
        let bundleID = item.bundleIdentifier
        let appName = item.appName
        let title = item.title
        let escapedTitle = title.replacingOccurrences(of: "\"", with: "\\\"")
        let escapedProject = item.projectName.replacingOccurrences(of: "\"", with: "\\\"")

        MRUManager.shared.recordActivation(for: pid)

        // 1. Unhide target application if hidden & activate application
        if let app = item.runningApplication {
            if app.isHidden {
                app.unhide()
            }
            app.activate()
        }

        // 2. Un-minimize from Dock if dockElement exists
        if let dockEl = item.dockElement {
            AXUIElementPerformAction(dockEl, kAXPressAction as CFString)
        }

        // 3. Set Application Frontmost in Accessibility
        let appEl = AXUIElementCreateApplication(pid)
        AXUIElementSetAttributeValue(appEl, "AXFrontmost" as CFString, kCFBooleanTrue)

        // 4. Target Window Direct AX Raise & Focus
        if let axWin = item.axElement {
            AXUIElementSetAttributeValue(axWin, kAXMinimizedAttribute as CFString, kCFBooleanFalse)
            AXUIElementSetAttributeValue(axWin, kAXMainAttribute as CFString, kCFBooleanTrue)
            AXUIElementSetAttributeValue(axWin, kAXFocusedAttribute as CFString, kCFBooleanTrue)
            AXUIElementPerformAction(axWin, kAXRaiseAction as CFString)
        }

        // 5. High-Reliability Native "Window" Menu Clicker (Flawless for Antigravity, VS Code, Cursor, Electron)
        let menuClickScript = """
        tell application "System Events"
            tell process "\(appName)"
                set frontmost to true
                try
                    repeat with mi in (menu items of menu "Window" of menu bar 1)
                        try
                            set miName to name of mi
                            if miName contains "\(escapedProject)" or miName contains "\(escapedTitle)" then
                                click mi
                                exit repeat
                            end if
                        end try
                    end repeat
                end try
            end tell
        end tell
        """
        DispatchQueue.global(qos: .userInteractive).async {
            if let s = NSAppleScript(source: menuClickScript) {
                var err: NSDictionary?
                s.executeAndReturnError(&err)
            }
        }

        // 6. App-Specific Scripting Index Raise (Xcode, Brave, Chrome, Safari, Finder)
        if bundleID == "com.apple.dt.Xcode" {
            let script = """
            tell application "Xcode"
                activate
                try
                    repeat with w in windows
                        if name of w contains "\(escapedTitle)" then
                            set index of w to 1
                            exit repeat
                        end if
                    end repeat
                on error
                    try
                        repeat with w in windows
                            if name of w contains "\(escapedProject)" then
                                set index of w to 1
                                exit repeat
                            end if
                        end repeat
                    end try
                end try
            end tell
            """
            DispatchQueue.global(qos: .userInteractive).async {
                if let s = NSAppleScript(source: script) {
                    var err: NSDictionary?
                    s.executeAndReturnError(&err)
                }
            }
        } else if bundleID == "com.brave.Browser" || bundleID == "com.google.Chrome" {
            let browserName = (bundleID == "com.brave.Browser") ? "Brave Browser" : "Google Chrome"
            let shortTitle = escapedTitle.components(separatedBy: " - ").first ?? escapedTitle
            let script = """
            tell application "\(browserName)"
                activate
                try
                    repeat with w in windows
                        if title of w contains "\(shortTitle)" then
                            set index of w to 1
                            exit repeat
                        end if
                    end repeat
                end try
            end tell
            """
            DispatchQueue.global(qos: .userInteractive).async {
                if let s = NSAppleScript(source: script) {
                    var err: NSDictionary?
                    s.executeAndReturnError(&err)
                }
            }
        } else if bundleID == "com.apple.finder" {
            let script = """
            tell application "Finder"
                activate
                try
                    repeat with w in windows
                        if name of w contains "\(escapedTitle)" then
                            set index of w to 1
                            exit repeat
                        end if
                    end repeat
                end try
            end tell
            """
            DispatchQueue.global(qos: .userInteractive).async {
                if let s = NSAppleScript(source: script) {
                    var err: NSDictionary?
                    s.executeAndReturnError(&err)
                }
            }
        }

        // 7. System Events AXRaise Fallback
        let seScript = """
        tell application "System Events"
            tell process "\(appName)"
                set frontmost to true
                try
                    repeat with w in windows
                        if name of w contains "\(escapedProject)" or name of w contains "\(escapedTitle)" then
                            perform action "AXRaise" of w
                            try
                                set value of attribute "AXMain" of w to true
                            end try
                            try
                                set value of attribute "AXFocused" of w to true
                            end try
                            exit repeat
                        end if
                    end repeat
                end try
            end tell
        end tell
        """
        DispatchQueue.global(qos: .userInteractive).async {
            if let s = NSAppleScript(source: seScript) {
                var err: NSDictionary?
                s.executeAndReturnError(&err)
            }
        }

        // 8. Reinforcement raises at +0.03s and +0.08s
        for delay in [0.03, 0.08] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                let freshAppEl = AXUIElementCreateApplication(pid)
                AXUIElementSetAttributeValue(freshAppEl, "AXFrontmost" as CFString, kCFBooleanTrue)

                var wRef: CFTypeRef?
                if AXUIElementCopyAttributeValue(freshAppEl, kAXWindowsAttribute as CFString, &wRef) == .success,
                   let freshWins = wRef as? [AXUIElement] {
                    for w in freshWins {
                        var tRef: CFTypeRef?
                        if AXUIElementCopyAttributeValue(w, kAXTitleAttribute as CFString, &tRef) == .success,
                           let t = tRef as? String {
                            if t.contains(item.projectName) || t.contains(title) || title.contains(t) {
                                AXUIElementSetAttributeValue(w, kAXMinimizedAttribute as CFString, kCFBooleanFalse)
                                AXUIElementSetAttributeValue(w, kAXMainAttribute as CFString, kCFBooleanTrue)
                                AXUIElementSetAttributeValue(w, kAXFocusedAttribute as CFString, kCFBooleanTrue)
                                AXUIElementPerformAction(w, kAXRaiseAction as CFString)
                                break
                            }
                        }
                    }
                } else if let axWin = item.axElement {
                    AXUIElementSetAttributeValue(axWin, kAXMinimizedAttribute as CFString, kCFBooleanFalse)
                    AXUIElementSetAttributeValue(axWin, kAXMainAttribute as CFString, kCFBooleanTrue)
                    AXUIElementSetAttributeValue(axWin, kAXFocusedAttribute as CFString, kCFBooleanTrue)
                    AXUIElementPerformAction(axWin, kAXRaiseAction as CFString)
                }
            }
        }
    }
}
