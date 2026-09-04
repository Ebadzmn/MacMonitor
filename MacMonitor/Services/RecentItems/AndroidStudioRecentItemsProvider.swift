//
//  AndroidStudioRecentItemsProvider.swift
//  MacMonitor
//
//  Discovers and launches Android Studio projects.
//

import AppKit
import Foundation
import UniformTypeIdentifiers

public final class AndroidStudioRecentItemsProvider: AppRecentItemsProvider {
    public static let shared = AndroidStudioRecentItemsProvider()

    public let appName: String = "Android Studio"
    public let bundleIdentifier: String = "com.google.android.studio"
    public let searchKeywords: [String] = ["and", "stu", "android", "studio", "android studio", "androidstudio", "gradle", "apk", "ide"]

    private var cachedProjects: [RecentProjectItem] = []
    private var lastFetchTime: Date?
    private let cacheDuration: TimeInterval = 6.0

    private init() {}

    public var appIcon: NSImage {
        if let appUrl = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) {
            return NSWorkspace.shared.icon(forFile: appUrl.path)
        }
        let fallback = "/Applications/Android Studio.app"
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
        let fileURL = URL(fileURLWithPath: item.path)
        guard FileManager.default.fileExists(atPath: item.path) else { return }

        if let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) {
            let config = NSWorkspace.OpenConfiguration()
            config.activates = true
            NSWorkspace.shared.open([fileURL], withApplicationAt: appURL, configuration: config) { (_, error) in
                if let error = error {
                    print("AndroidStudioRecentItemsProvider: Error opening: \(error.localizedDescription)")
                    NSWorkspace.shared.open(fileURL)
                }
            }
        } else {
            NSWorkspace.shared.open(fileURL)
        }
    }

    private func filterItems(_ items: [RecentProjectItem], query: String, limit: Int) -> [RecentProjectItem] {
        if query.isEmpty || query == "and" || query == "stu" || query == "android" || query == "studio" || query == "android studio" || query == "androidstudio" || query == "ide" {
            return Array(items.prefix(limit))
        }

        var cleanQuery = query
        for prefix in ["android studio ", "androidstudio ", "android ", "studio ", "and ", "stu "] {
            if cleanQuery.hasPrefix(prefix) {
                cleanQuery = String(cleanQuery.dropFirst(prefix.count)).trimmingCharacters(in: .whitespaces)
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
        let home = NSHomeDirectory()
        let googleSupportDir = "\(home)/Library/Application Support/Google"
        guard FileManager.default.fileExists(atPath: googleSupportDir) else { return [] }

        guard let subdirs = try? FileManager.default.contentsOfDirectory(atPath: googleSupportDir) else { return [] }

        var foundPaths: [String] = []
        var seen: Set<String> = []

        for dir in subdirs where dir.lowercased().contains("androidstudio") {
            let recentXml = "\(googleSupportDir)/\(dir)/options/recentProjects.xml"
            if FileManager.default.fileExists(atPath: recentXml),
               let content = try? String(contentsOfFile: recentXml, encoding: .utf8) {
                let parsedPaths = extractPathsFromXml(content: content, homeDir: home)
                for path in parsedPaths {
                    if seen.insert(path).inserted {
                        foundPaths.append(path)
                    }
                }
            }
        }

        let icon = self.appIcon
        var results: [RecentProjectItem] = []

        for path in foundPaths {
            guard FileManager.default.fileExists(atPath: path) else { continue }
            let url = URL(fileURLWithPath: path)
            let name = url.lastPathComponent
            guard !name.isEmpty else { continue }

            let attributes = try? FileManager.default.attributesOfItem(atPath: path)
            let modDate = attributes?[.modificationDate] as? Date
            let shortened = VSCodeBasedRecentItemsHelper.shortenPath(path)

            let projectItem = RecentProjectItem(
                id: "androidstudio-\(path)",
                name: name,
                path: path,
                icon: icon,
                appName: appName,
                bundleIdentifier: bundleIdentifier,
                subtitle: "Android Project • \(shortened)",
                lastModified: modDate,
                isWorkspace: true
            )
            results.append(projectItem)
        }

        results.sort { (a, b) -> Bool in
            guard let dateA = a.lastModified else { return false }
            guard let dateB = b.lastModified else { return true }
            return dateA > dateB
        }

        return results
    }

    private func extractPathsFromXml(content: String, homeDir: String) -> [String] {
        var paths: [String] = []
        let pattern = "<entry key=\"([^\"]+)\""
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []) else { return [] }

        let nsString = content as NSString
        let matches = regex.matches(in: content, options: [], range: NSRange(location: 0, length: nsString.length))

        for match in matches {
            if match.numberOfRanges > 1 {
                var rawPath = nsString.substring(with: match.range(at: 1))
                rawPath = rawPath.replacingOccurrences(of: "$USER_HOME$", with: homeDir)
                if !paths.contains(rawPath) {
                    paths.append(rawPath)
                }
            }
        }
        return paths
    }
}
