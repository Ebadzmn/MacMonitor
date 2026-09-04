//
//  CursorRecentItemsProvider.swift
//  MacMonitor
//
//  Discovers and launches Cursor IDE projects and workspaces.
//

import AppKit
import Foundation
import UniformTypeIdentifiers

public final class CursorRecentItemsProvider: AppRecentItemsProvider {
    public static let shared = CursorRecentItemsProvider()

    public let appName: String = "Cursor"
    public let bundleIdentifier: String = "com.todesktop.230313mzl4w4u92"
    public let searchKeywords: [String] = ["cur", "cursor", "crs", "cursor ide", "cursor ai", "ide"]

    private var cachedProjects: [RecentProjectItem] = []
    private var lastFetchTime: Date?
    private let cacheDuration: TimeInterval = 5.0

    private init() {}

    public var appIcon: NSImage {
        if let appUrl = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) {
            return NSWorkspace.shared.icon(forFile: appUrl.path)
        }
        let fallback = "/Applications/Cursor.app"
        if FileManager.default.fileExists(atPath: fallback) {
            return NSWorkspace.shared.icon(forFile: fallback)
        }
        return NSWorkspace.shared.icon(for: .application)
    }

    public func fetchRecentItems(matching query: String, limit: Int = 30) -> [RecentProjectItem] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        if let lastFetch = lastFetchTime, Date().timeIntervalSince(lastFetch) < cacheDuration, !cachedProjects.isEmpty {
            return filterItems(cachedProjects, query: trimmed, limit: limit)
        }

        let discovered = discoverProjects()
        self.cachedProjects = discovered
        self.lastFetchTime = Date()

        return filterItems(discovered, query: trimmed, limit: limit)
    }

    public func openItem(_ item: RecentProjectItem) {
        VSCodeBasedRecentItemsHelper.openPath(item.path, bundleIdentifier: bundleIdentifier, appName: appName)
    }

    // MARK: - Internal Discovery

    private func filterItems(_ items: [RecentProjectItem], query: String, limit: Int) -> [RecentProjectItem] {
        if query.isEmpty || query == "cur" || query == "cursor" || query == "crs" || query == "ide" {
            return Array(items.prefix(limit))
        }

        var cleanQuery = query
        let prefixes = ["cursor ", "cur ", "crs "]
        for p in prefixes {
            if cleanQuery.hasPrefix(p) {
                cleanQuery = String(cleanQuery.dropFirst(p.count)).trimmingCharacters(in: .whitespaces)
                break
            }
        }

        if cleanQuery.isEmpty {
            return Array(items.prefix(limit))
        }

        let filtered = items.filter { item in
            item.name.localizedCaseInsensitiveContains(cleanQuery) ||
            item.path.localizedCaseInsensitiveContains(cleanQuery)
        }

        return Array(filtered.prefix(limit))
    }

    private func discoverProjects() -> [RecentProjectItem] {
        let paths = VSCodeBasedRecentItemsHelper.discoverRecentPaths(appSupportFolderName: "Cursor")
        let icon = self.appIcon

        var results: [RecentProjectItem] = []
        for item in paths {
            let url = URL(fileURLWithPath: item.path)
            let name = url.lastPathComponent
            guard !name.isEmpty else { continue }

            var isDirectory: ObjCBool = false
            FileManager.default.fileExists(atPath: item.path, isDirectory: &isDirectory)
            let shortened = VSCodeBasedRecentItemsHelper.shortenPath(item.path)
            let typeBadge = isDirectory.boolValue ? "Project Folder" : "File"

            let projectItem = RecentProjectItem(
                id: "cursor-\(item.path)",
                name: name,
                path: item.path,
                icon: icon,
                appName: appName,
                bundleIdentifier: bundleIdentifier,
                subtitle: "\(typeBadge) • \(shortened)",
                lastModified: item.lastModified,
                isWorkspace: isDirectory.boolValue
            )
            results.append(projectItem)
        }

        return results
    }
}
