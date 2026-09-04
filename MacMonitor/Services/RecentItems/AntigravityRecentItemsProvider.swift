//
//  AntigravityRecentItemsProvider.swift
//  MacMonitor
//
//  Discovers and launches Antigravity IDE projects and workspaces.
//

import AppKit
import Foundation
import UniformTypeIdentifiers

public final class AntigravityRecentItemsProvider: AppRecentItemsProvider {
    public static let shared = AntigravityRecentItemsProvider()

    public let appName: String = "Antigravity IDE"
    public let bundleIdentifier: String = "com.google.antigravity-ide"
    public let searchKeywords: [String] = ["ant", "antigravity", "antigrvity", "agy", "gem", "gemini", "antigravity ide", "ide"]

    private var cachedProjects: [RecentProjectItem] = []
    private var lastFetchTime: Date?
    private let cacheDuration: TimeInterval = 5.0

    private init() {}

    public var appIcon: NSImage {
        if let appUrl = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) {
            return NSWorkspace.shared.icon(forFile: appUrl.path)
        }
        let fallback = "/Applications/Antigravity IDE.app"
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
        if query.isEmpty || query == "ant" || query == "antigravity" || query == "agy" || query == "ide" {
            return Array(items.prefix(limit))
        }

        var cleanQuery = query
        let prefixes = ["antigravity ", "antigrvity ", "ant ", "agy ", "gem "]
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
        let paths = VSCodeBasedRecentItemsHelper.discoverRecentPaths(appSupportFolderName: "Antigravity IDE")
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
                id: "antigravity-\(item.path)",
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
