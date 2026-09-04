//
//  AppRecentItemsProvider.swift
//  MacMonitor
//
//  Extensible protocol for retrieving application recent projects and files.
//

import AppKit
import Foundation

public protocol AppRecentItemsProvider: AnyObject {
    var appName: String { get }
    var bundleIdentifier: String { get }
    var searchKeywords: [String] { get }
    
    /// Checks if this provider handles the given search query
    func matchesQuery(_ query: String) -> Bool
    
    /// Fetches recent projects/files for this app matching query
    func fetchRecentItems(matching query: String, limit: Int) -> [RecentProjectItem]
    
    /// Opens the specified recent project directly in the host application
    func openItem(_ item: RecentProjectItem)
}

public extension AppRecentItemsProvider {
    func matchesQuery(_ query: String) -> Bool {
        let low = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !low.isEmpty else { return false }
        
        let tokens = low.components(separatedBy: .whitespaces).filter { !$0.isEmpty }
        let firstToken = tokens.first ?? low
        
        let cleanName = appName.lowercased()
        // Match exact, prefix, or if firstToken matches the start of the app name (at least 2-3 chars)
        if cleanName == firstToken || cleanName.hasPrefix(firstToken) || (firstToken.count >= 2 && cleanName.hasPrefix(firstToken)) {
            return true
        }
        
        for keyword in searchKeywords {
            let kw = keyword.lowercased()
            if kw == firstToken || kw.hasPrefix(firstToken) || (firstToken.count >= 2 && kw.hasPrefix(firstToken)) {
                return true
            }
        }
        
        return false
    }
}
