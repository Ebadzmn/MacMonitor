//
//  AppRecentItemsRegistry.swift
//  MacMonitor
//
//  Central registry for all App Recent Items providers.
//

import AppKit
import Foundation

public final class AppRecentItemsRegistry {
    public static let shared = AppRecentItemsRegistry()

    private var providers: [AppRecentItemsProvider] = []

    private init() {
        registerDefaultProviders()
    }

    private func registerDefaultProviders() {
        register(XcodeRecentItemsProvider.shared)
        register(AntigravityRecentItemsProvider.shared)
        register(VSCodeRecentItemsProvider.shared)
        register(AndroidStudioRecentItemsProvider.shared)
        register(CursorRecentItemsProvider.shared)
    }

    public func register(_ provider: AppRecentItemsProvider) {
        providers.append(provider)
    }

    /// Returns the provider matching the given search query if the query targets a specific app directly
    public func matchingProvider(for query: String) -> AppRecentItemsProvider? {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return providers.first { $0.matchesQuery(trimmed) }
    }

    /// Returns all registered providers
    public var allProviders: [AppRecentItemsProvider] {
        return providers
    }

    /// Queries registered providers based on the user's search text
    public func search(query: String, limit: Int = 30) -> [RecentProjectItem] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        var results: [RecentProjectItem] = []
        var seenIDs: Set<String> = []

        // If a specific provider is matched (e.g. "antigravity", "xcode", "vscode", "android")
        let matchingProviders = providers.filter { $0.matchesQuery(trimmed) }
        if !matchingProviders.isEmpty {
            for provider in matchingProviders {
                let items = provider.fetchRecentItems(matching: trimmed, limit: limit)
                for item in items {
                    if seenIDs.insert(item.id).inserted {
                        results.append(item)
                    }
                }
            }
            return Array(results.prefix(limit))
        }

        // General search across all providers
        for provider in providers {
            let items = provider.fetchRecentItems(matching: trimmed, limit: limit)
            for item in items {
                if seenIDs.insert(item.id).inserted {
                    results.append(item)
                }
            }
        }

        return Array(results.prefix(limit))
    }

    /// Converts a RecentProjectItem to a WindowItem for switcher display
    public func convertToWindowItem(_ item: RecentProjectItem, index: Int) -> WindowItem {
        return WindowItem(
            id: item.id,
            windowID: nil,
            appName: item.appName,
            bundleIdentifier: item.bundleIdentifier,
            processIdentifier: 0,
            icon: item.icon,
            title: item.name,
            projectName: item.name,
            subtitle: item.subtitle,
            isMinimized: false,
            isFullScreen: false,
            bounds: .zero,
            windowIndex: index,
            axElement: nil,
            dockElement: nil,
            runningApplication: nil,
            projectFilePath: item.path
        )
    }

    /// Opens the item using the appropriate provider
    public func openItem(_ item: RecentProjectItem) {
        if let provider = providers.first(where: { $0.bundleIdentifier == item.bundleIdentifier }) {
            provider.openItem(item)
        } else {
            NSWorkspace.shared.open(URL(fileURLWithPath: item.path))
        }
    }

    /// Opens a project by path and bundle identifier
    public func openPath(_ path: String, bundleIdentifier: String) {
        if let provider = providers.first(where: { $0.bundleIdentifier == bundleIdentifier }) {
            let tempItem = RecentProjectItem(
                id: path,
                name: URL(fileURLWithPath: path).lastPathComponent,
                path: path,
                icon: NSWorkspace.shared.icon(forFile: path),
                appName: provider.appName,
                bundleIdentifier: bundleIdentifier,
                subtitle: path
            )
            provider.openItem(tempItem)
        } else {
            NSWorkspace.shared.open(URL(fileURLWithPath: path))
        }
    }
}
