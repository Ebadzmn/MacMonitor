//
//  RecentProjectItem.swift
//  MacMonitor
//

import AppKit
import Foundation

public struct RecentProjectItem: Identifiable, Equatable, Hashable {
    public let id: String
    public let name: String
    public let path: String
    public let icon: NSImage
    public let appName: String
    public let bundleIdentifier: String
    public let subtitle: String
    public let lastModified: Date?
    public let isWorkspace: Bool

    public init(
        id: String,
        name: String,
        path: String,
        icon: NSImage,
        appName: String,
        bundleIdentifier: String,
        subtitle: String,
        lastModified: Date? = nil,
        isWorkspace: Bool = false
    ) {
        self.id = id
        self.name = name
        self.path = path
        self.icon = icon
        self.appName = appName
        self.bundleIdentifier = bundleIdentifier
        self.subtitle = subtitle
        self.lastModified = lastModified
        self.isWorkspace = isWorkspace
    }

    public static func == (lhs: RecentProjectItem, rhs: RecentProjectItem) -> Bool {
        lhs.id == rhs.id
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
