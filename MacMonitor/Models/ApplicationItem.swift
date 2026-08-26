//
//  ApplicationItem.swift
//  MacMonitor
//

import AppKit

public struct ApplicationItem: Identifiable, Equatable, Hashable {
    public let id: String
    public let processIdentifier: pid_t
    public let bundleIdentifier: String?
    public let localizedName: String
    public let icon: NSImage
    public var isMinimized: Bool
    public var isHidden: Bool
    public var hasVisibleWindows: Bool
    public var windows: [WindowItem]
    public var activeWindowIndex: Int
    public let runningApplication: NSRunningApplication

    public var windowCount: Int {
        return windows.count
    }

    public var hasMultipleWindows: Bool {
        return windows.count > 1
    }

    public var activeWindow: WindowItem? {
        guard !windows.isEmpty else { return nil }
        let idx = max(0, min(activeWindowIndex, windows.count - 1))
        return windows[idx]
    }

    public init(
        processIdentifier: pid_t,
        bundleIdentifier: String?,
        localizedName: String,
        icon: NSImage,
        isMinimized: Bool = false,
        isHidden: Bool = false,
        hasVisibleWindows: Bool = true,
        windows: [WindowItem] = [],
        activeWindowIndex: Int = 0,
        runningApplication: NSRunningApplication
    ) {
        self.id = "\(processIdentifier)-\(bundleIdentifier ?? localizedName)"
        self.processIdentifier = processIdentifier
        self.bundleIdentifier = bundleIdentifier
        self.localizedName = localizedName
        self.icon = icon
        self.isMinimized = isMinimized
        self.isHidden = isHidden
        self.hasVisibleWindows = hasVisibleWindows
        self.windows = windows
        self.activeWindowIndex = activeWindowIndex
        self.runningApplication = runningApplication
    }

    public static func == (lhs: ApplicationItem, rhs: ApplicationItem) -> Bool {
        return lhs.id == rhs.id
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
