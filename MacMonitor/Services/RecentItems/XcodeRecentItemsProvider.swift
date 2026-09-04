//
//  XcodeRecentItemsProvider.swift
//  MacMonitor
//
//  Discovers and launches Xcode projects and workspaces directly into Xcode.
//

import AppKit
import Foundation
import UniformTypeIdentifiers

public final class XcodeRecentItemsProvider: AppRecentItemsProvider {
    public static let shared = XcodeRecentItemsProvider()

    public let appName: String = "Xcode"
    public let bundleIdentifier: String = "com.apple.dt.Xcode"
    public let searchKeywords: [String] = ["xco", "xcode", "xc", "xcd", "swift", "ios", "macos", "xcodeproj", "xcworkspace"]

    private var cachedProjects: [RecentProjectItem] = []
    private var lastFetchTime: Date?
    private let cacheDuration: TimeInterval = 8.0

    private init() {}

    public var xcodeIcon: NSImage {
        if let xcodeUrl = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) {
            return NSWorkspace.shared.icon(forFile: xcodeUrl.path)
        }
        return NSWorkspace.shared.icon(for: .application)
    }

    public func fetchRecentItems(matching query: String, limit: Int = 30) -> [RecentProjectItem] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        // Check in-memory cache freshness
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
        guard FileManager.default.fileExists(atPath: item.path) else {
            print("XcodeRecentItemsProvider: File does not exist at \(item.path)")
            return
        }

        if let xcodeURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) {
            let configuration = NSWorkspace.OpenConfiguration()
            configuration.activates = true

            NSWorkspace.shared.open([fileURL], withApplicationAt: xcodeURL, configuration: configuration) { (app, error) in
                if let error = error {
                    print("XcodeRecentItemsProvider: Failed to open in Xcode: \(error.localizedDescription)")
                    NSWorkspace.shared.open(fileURL)
                }
            }
        } else {
            NSWorkspace.shared.open(fileURL)
        }
    }

    // MARK: - Internal Discovery

    private func filterItems(_ items: [RecentProjectItem], query: String, limit: Int) -> [RecentProjectItem] {
        if query.isEmpty || query == "xco" || query == "xcode" || query == "xc" || query == "xcd" {
            return Array(items.prefix(limit))
        }

        // Clean query (e.g. "xcode macmonitor" -> "macmonitor")
        var cleanQuery = query
        let prefixes = ["xcode ", "xco ", "xc ", "xcd "]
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
        let homeDir = NSHomeDirectory()
        let pipe = Pipe()
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/mdfind")
        process.arguments = [
            "kMDItemDisplayName == '*.xcodeproj' || kMDItemDisplayName == '*.xcworkspace' || kMDItemContentType == 'com.apple.xcode.project' || kMDItemContentType == 'com.apple.dt.document.workspace'",
            "-onlyin", homeDir
        ]
        process.standardOutput = pipe
        process.standardError = Pipe()

        do {
            try process.run()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()

            guard let output = String(data: data, encoding: .utf8) else { return [] }
            let lines = output.components(separatedBy: .newlines)

            var results: [RecentProjectItem] = []
            var seenFolders: Set<String> = []

            for line in lines {
                let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty, !shouldIgnorePath(trimmed) else { continue }

                let url = URL(fileURLWithPath: trimmed)
                let parentFolder = url.deletingLastPathComponent().path

                // If folder contains both .xcworkspace and .xcodeproj, prioritize workspace
                let isWorkspace = trimmed.hasSuffix(".xcworkspace")
                if isWorkspace {
                    // Replace previous non-workspace in same folder if present
                    if let existingIdx = results.firstIndex(where: { URL(fileURLWithPath: $0.path).deletingLastPathComponent().path == parentFolder }) {
                        results.remove(at: existingIdx)
                    }
                } else {
                    if seenFolders.contains(parentFolder) {
                        continue
                    }
                }

                seenFolders.insert(parentFolder)

                if let item = createProjectItem(from: trimmed, isWorkspace: isWorkspace) {
                    results.append(item)
                }
            }

            // Sort by most recently modified
            results.sort { (a, b) -> Bool in
                guard let dateA = a.lastModified else { return false }
                guard let dateB = b.lastModified else { return true }
                return dateA > dateB
            }

            return results
        } catch {
            print("XcodeRecentItemsProvider: mdfind error: \(error)")
            return []
        }
    }

    private func shouldIgnorePath(_ path: String) -> Bool {
        let low = path.lowercased()
        return low.contains("/pods/") ||
               low.contains("/pods.xcodeproj") ||
               low.contains("/deriveddata/") ||
               low.contains("/sourcepackages/") ||
               low.contains("/checkouts/") ||
               low.contains("/carthage/") ||
               low.contains("/build/") ||
               low.contains("/.build/") ||
               low.contains("/node_modules/") ||
               low.contains("/.symlinks/") ||
               low.contains(".xcodeproj.tmpl")
    }

    private func createProjectItem(from path: String, isWorkspace: Bool) -> RecentProjectItem? {
        let url = URL(fileURLWithPath: path)
        var name = url.deletingPathExtension().lastPathComponent
        guard !name.isEmpty else { return nil }

        // Disambiguate generic names like 'Runner'
        if name.lowercased() == "runner" {
            let parent = url.deletingLastPathComponent().deletingLastPathComponent().lastPathComponent
            if !parent.isEmpty && parent != "/" {
                name = "\(parent) (iOS)"
            }
        }

        let attributes = try? FileManager.default.attributesOfItem(atPath: path)
        let modDate = attributes?[.modificationDate] as? Date
        let shortened = shortenPath(path)
        let typeBadge = isWorkspace ? "Xcode Workspace" : "Xcode Project"

        return RecentProjectItem(
            id: path,
            name: name,
            path: path,
            icon: xcodeIcon,
            appName: "Xcode",
            bundleIdentifier: bundleIdentifier,
            subtitle: "\(typeBadge) • \(shortened)",
            lastModified: modDate,
            isWorkspace: isWorkspace
        )
    }

    private func shortenPath(_ path: String) -> String {
        let home = NSHomeDirectory()
        if path.hasPrefix(home) {
            let relative = path.dropFirst(home.count)
            return "~" + relative
        }
        return path
    }
}
