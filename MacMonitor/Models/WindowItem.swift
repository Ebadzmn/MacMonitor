//
//  WindowItem.swift
//  MacMonitor
//

import AppKit
import CoreGraphics
import ApplicationServices
import UniformTypeIdentifiers

public struct WindowItem: Identifiable, Equatable, Hashable {
    public let id: String
    public let windowID: CGWindowID?
    public let appName: String
    public let bundleIdentifier: String
    public let processIdentifier: pid_t
    public let icon: NSImage
    public let title: String
    public let projectName: String
    public let subtitle: String
    public let isMinimized: Bool
    public let isFullScreen: Bool
    public let bounds: CGRect
    public var windowIndex: Int
    public let axElement: AXUIElement?
    public let dockElement: AXUIElement?
    public let runningApplication: NSRunningApplication?
    public let projectFilePath: String?

    public init(
        id: String,
        windowID: CGWindowID? = nil,
        appName: String,
        bundleIdentifier: String = "",
        processIdentifier: pid_t = 0,
        icon: NSImage = NSWorkspace.shared.icon(for: .application),
        title: String,
        projectName: String? = nil,
        subtitle: String? = nil,
        isMinimized: Bool = false,
        isFullScreen: Bool = false,
        bounds: CGRect = .zero,
        windowIndex: Int = 1,
        axElement: AXUIElement? = nil,
        dockElement: AXUIElement? = nil,
        runningApplication: NSRunningApplication? = nil,
        projectFilePath: String? = nil
    ) {
        self.id = id
        self.windowID = windowID
        self.appName = appName
        self.bundleIdentifier = bundleIdentifier
        self.processIdentifier = processIdentifier
        self.icon = icon
        self.title = title
        self.projectName = (projectName?.isEmpty == false) ? projectName! : (title.isEmpty ? appName : title)
        self.subtitle = subtitle ?? ""
        self.isMinimized = isMinimized
        self.isFullScreen = isFullScreen
        self.bounds = bounds
        self.windowIndex = windowIndex
        self.axElement = axElement
        self.dockElement = dockElement
        self.runningApplication = runningApplication
        self.projectFilePath = projectFilePath
    }

    public static func == (lhs: WindowItem, rhs: WindowItem) -> Bool {
        return lhs.id == rhs.id
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
