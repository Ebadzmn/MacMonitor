//
//  XcodeProjectDiscoveryService.swift
//  MacMonitor
//
//  Discovers recent and indexed Xcode projects, workspaces, and Swift packages.
//  Provides instant search results and one-click opening in Xcode.
//

import AppKit
import Foundation
import UniformTypeIdentifiers

public struct XcodeRecentProject: Identifiable, Equatable, Hashable {
    public let id: String
    public let name: String
    public let path: String
    public let lastModified: Date?
    public let isWorkspace: Bool

    public var url: URL {
        URL(fileURLWithPath: path)
    }
}

public final class XcodeProjectDiscoveryService {
    public static let shared = XcodeProjectDiscoveryService()

    private var cachedProjects: [XcodeRecentProject] = []
    private var lastFetchTime: Date?
    private let cacheDuration: TimeInterval = 10.0 // Cache for 10 seconds for instant responsiveness

    private init() {}

    /// Get Xcode app icon
    public var xcodeIcon: NSImage {
        if let xcodeUrl = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.dt.Xcode") {
            return NSWorkspace.shared.icon(forFile: xcodeUrl.path)
        }
        return NSWorkspace.shared.icon(for: .application)
    }

    /// Fetches Xcode projects matching a query (or all recent projects if query is empty/xcode)
    public func fetchRecentProjects(matching query: String = "", limit: Int = 15) -> [XcodeRecentProject] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        // Return cached projects immediately if available
        if !cachedProjects.isEmpty {
            return filterProjects(cachedProjects, query: trimmed, limit: limit)
        }

        // Fast discovery without blocking recursive folder scanning
        let projects = discoverProjectsFromSpotlight()
        self.cachedProjects = projects
        self.lastFetchTime = Date()

        return filterProjects(projects, query: trimmed, limit: limit)
    }

    /// Background refresh to keep projects up to date without main thread lag
    public func refreshCacheInBackground() {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            let projects = self.discoverProjectsFromSpotlight()
            DispatchQueue.main.async {
                self.cachedProjects = projects
                self.lastFetchTime = Date()
            }
        }
    }

    /// Converts an XcodeRecentProject into a WindowItem for seamless switcher integration
    public func convertToWindowItem(_ project: XcodeRecentProject, index: Int) -> WindowItem {
        let subtitle = project.isWorkspace ? "Xcode Workspace" : "Xcode Project"
        let shortenedPath = shortenPath(project.path)

        return WindowItem(
            id: "xcode-recent-\(project.path)",
            windowID: nil,
            appName: "Xcode",
            bundleIdentifier: "com.apple.dt.Xcode",
            processIdentifier: 0,
            icon: xcodeIcon,
            title: project.name,
            projectName: project.name,
            subtitle: "\(subtitle) • \(shortenedPath)",
            isMinimized: false,
            isFullScreen: false,
            bounds: .zero,
            windowIndex: index,
            axElement: nil,
            dockElement: nil,
            runningApplication: nil,
            projectFilePath: project.path
        )
    }

    /// Opens a project file path in Xcode directly
    public func openInXcode(filePath: String) {
        let fileURL = URL(fileURLWithPath: filePath)
        guard FileManager.default.fileExists(atPath: filePath) else {
            print("XcodeProjectDiscoveryService: File does not exist at \(filePath)")
            return
        }

        if let xcodeURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.dt.Xcode") {
            let configuration = NSWorkspace.OpenConfiguration()
            configuration.activates = true

            NSWorkspace.shared.open([fileURL], withApplicationAt: xcodeURL, configuration: configuration) { (app, error) in
                if let error = error {
                    print("XcodeProjectDiscoveryService: Failed to open in Xcode: \(error.localizedDescription)")
                    // Fallback to default open
                    NSWorkspace.shared.open(fileURL)
                }
            }
        } else {
            NSWorkspace.shared.open(fileURL)
        }
    }

    // MARK: - Internal Discovery

    private func filterProjects(_ projects: [XcodeRecentProject], query: String, limit: Int = 50) -> [XcodeRecentProject] {
        if query.isEmpty || query == "xcode" || query == "xc" {
            return Array(projects.prefix(limit))
        }

        // Clean query (e.g. if user typed "xcode swift" -> "swift")
        let cleanedQuery: String
        if query.hasPrefix("xcode ") {
            cleanedQuery = String(query.dropFirst(6)).trimmingCharacters(in: .whitespaces)
        } else if query.hasPrefix("xc ") {
            cleanedQuery = String(query.dropFirst(3)).trimmingCharacters(in: .whitespaces)
        } else {
            cleanedQuery = query
        }

        let filtered = projects.filter { project in
            if project.name.localizedCaseInsensitiveContains(cleanedQuery) {
                return true
            }
            if project.path.localizedCaseInsensitiveContains(cleanedQuery) {
                return true
            }
            return false
        }

        return Array(filtered.prefix(limit))
    }

    private func discoverProjectsFromSpotlight() -> [XcodeRecentProject] {
        var foundPaths: Set<String> = []
        var results: [XcodeRecentProject] = []

        let homeDir = NSHomeDirectory()

        // Fast comprehensive Spotlight query matching both extension and content types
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

            if let output = String(data: data, encoding: .utf8) {
                let lines = output.components(separatedBy: .newlines)
                for line in lines {
                    let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty else { continue }

                    // Skip internal Pods, Carthage, DerivedData, build directories, flutter internal source packages
                    if shouldIgnorePath(trimmed) { continue }

                    if foundPaths.insert(trimmed).inserted {
                        if let item = createProjectItem(from: trimmed) {
                            results.append(item)
                        }
                    }
                }
            }
        } catch {
            print("XcodeProjectDiscoveryService: mdfind error: \(error)")
        }

        // Sort by last modified date descending
        results.sort { (a, b) -> Bool in
            guard let dateA = a.lastModified else { return false }
            guard let dateB = b.lastModified else { return true }
            return dateA > dateB
        }

        return results
    }

    private func shouldIgnorePath(_ path: String) -> Bool {
        let lowercase = path.lowercased()
        return lowercase.contains("/pods/") ||
               lowercase.contains("/pods.xcodeproj") ||
               lowercase.contains("/deriveddata/") ||
               lowercase.contains("/sourcepackages/") ||
               lowercase.contains("/checkouts/") ||
               lowercase.contains("/carthage/") ||
               lowercase.contains("/build/") ||
               lowercase.contains("/.build/") ||
               lowercase.contains("/node_modules/") ||
               lowercase.contains("/.symlinks/")
    }

    private func createProjectItem(from path: String) -> XcodeRecentProject? {
        let url = URL(fileURLWithPath: path)
        let filename = url.lastPathComponent
        let isWorkspace = filename.hasSuffix(".xcworkspace")
        
        var name = url.deletingPathExtension().lastPathComponent
        guard !name.isEmpty else { return nil }

        // If generic Flutter project name like 'Runner', use parent project folder name for clarity!
        if name.lowercased() == "runner" {
            let parentFolder = url.deletingLastPathComponent().deletingLastPathComponent().lastPathComponent
            if !parentFolder.isEmpty && parentFolder != "/" {
                name = "\(parentFolder) (iOS)"
            }
        }

        let attributes = try? FileManager.default.attributesOfItem(atPath: path)
        let modDate = attributes?[.modificationDate] as? Date

        return XcodeRecentProject(
            id: path,
            name: name,
            path: path,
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
