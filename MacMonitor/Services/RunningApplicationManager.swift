//
//  RunningApplicationManager.swift
//  MacMonitor
//

import AppKit
import CoreGraphics
import ApplicationServices

public final class RunningApplicationManager {
    public static let shared = RunningApplicationManager()

    private init() {}

    // MARK: - Application & Window Query

    /// Fetches all running GUI applications in MRU order with their complete list of WindowItems
    public func fetchRunningApplications(
        includeMinimized: Bool = true,
        includeAppsWithoutVisibleWindows: Bool = true,
        showCurrentApp: Bool = true
    ) -> [ApplicationItem] {
        let workspace = NSWorkspace.shared
        let myPID = ProcessInfo.processInfo.processIdentifier

        let runningApps = workspace.runningApplications.filter { app in
            guard app.activationPolicy == .regular else { return false }
            if !showCurrentApp && app.processIdentifier == myPID { return false }
            return true
        }

        let sortedApps = MRUManager.shared.sortMRU(applications: runningApps)
        let allWindows = WindowManager.shared.fetchAllActiveWindows(includeMinimized: includeMinimized)

        var appItems: [ApplicationItem] = []

        for app in sortedApps {
            let pid = app.processIdentifier
            let isHidden = app.isHidden
            let icon = ApplicationIconCache.shared.icon(for: app)
            let appName = app.localizedName ?? "Application"

            let appWins = allWindows.filter { $0.processIdentifier == pid }
            let hasVisible = !appWins.isEmpty && appWins.contains { !$0.isMinimized }
            let isAllMinimized = !appWins.isEmpty && appWins.allSatisfy { $0.isMinimized }

            let appItem = ApplicationItem(
                processIdentifier: pid,
                bundleIdentifier: app.bundleIdentifier,
                localizedName: appName,
                icon: icon,
                isMinimized: isAllMinimized,
                isHidden: isHidden,
                hasVisibleWindows: hasVisible,
                windows: appWins,
                activeWindowIndex: 0,
                runningApplication: app
            )

            appItems.append(appItem)
        }

        return appItems
    }

    // MARK: - Activation

    /// Activates an application
    public func activate(appItem: ApplicationItem) {
        MRUManager.shared.recordActivation(for: appItem.processIdentifier)

        if let activeWin = appItem.activeWindow {
            WindowManager.shared.activateWindowItem(activeWin)
        } else {
            if appItem.runningApplication.isHidden {
                appItem.runningApplication.unhide()
            }
            appItem.runningApplication.activate()
        }
    }

    /// Activates a specific window belonging to an application
    public func activateWindow(_ window: WindowItem, in appItem: ApplicationItem) {
        WindowManager.shared.activateWindowItem(window)
    }
}
