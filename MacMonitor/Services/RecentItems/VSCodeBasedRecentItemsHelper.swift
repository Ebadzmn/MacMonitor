//
//  VSCodeBasedRecentItemsHelper.swift
//  MacMonitor
//
//  Shared discovery utility for Code-OSS based editors (VS Code, Antigravity IDE, Cursor, etc.)
//

import AppKit
import Foundation
import UniformTypeIdentifiers

public enum VSCodeBasedRecentItemsHelper {
    
    /// Reads recently opened folder and file paths from SQLite state.vscdb and workspaceStorage
    public static func discoverRecentPaths(appSupportFolderName: String) -> [(path: String, lastModified: Date?)] {
        let home = NSHomeDirectory()
        let appSupportDir = "\(home)/Library/Application Support/\(appSupportFolderName)"
        let vscdbPath = "\(appSupportDir)/User/globalStorage/state.vscdb"
        let workspaceStorageDir = "\(appSupportDir)/User/workspaceStorage"
        
        var foundPaths: [String] = []
        var seen: Set<String> = []
        
        // 1. Read from state.vscdb (most recent and accurate list)
        if FileManager.default.fileExists(atPath: vscdbPath) {
            let dbPaths = readFromSqlite(dbPath: vscdbPath)
            for p in dbPaths {
                if seen.insert(p).inserted {
                    foundPaths.append(p)
                }
            }
        }
        
        // 2. Read from workspaceStorage directories
        if FileManager.default.fileExists(atPath: workspaceStorageDir),
           let subdirs = try? FileManager.default.contentsOfDirectory(atPath: workspaceStorageDir) {
            for dir in subdirs {
                let wsJson = "\(workspaceStorageDir)/\(dir)/workspace.json"
                if FileManager.default.fileExists(atPath: wsJson),
                   let data = try? Data(contentsOf: URL(fileURLWithPath: wsJson)),
                   let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let folderUri = json["folder"] as? String,
                   let url = URL(string: folderUri), url.isFileURL {
                    let cleanPath = url.path
                    if seen.insert(cleanPath).inserted {
                        foundPaths.append(cleanPath)
                    }
                }
            }
        }
        
        // Map to path and modification date, filtering out non-existent paths
        var results: [(path: String, lastModified: Date?)] = []
        for path in foundPaths {
            guard FileManager.default.fileExists(atPath: path) else { continue }
            let modDate = (try? FileManager.default.attributesOfItem(atPath: path)[.modificationDate] as? Date)
            results.append((path: path, lastModified: modDate))
        }
        
        return results
    }
    
    private static func readFromSqlite(dbPath: String) -> [String] {
        let pipe = Pipe()
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/sqlite3")
        proc.arguments = [dbPath, "SELECT value FROM ItemTable WHERE key = 'history.recentlyOpenedPathsList';"]
        proc.standardOutput = pipe
        proc.standardError = Pipe()
        
        do {
            try proc.run()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            proc.waitUntilExit()
            
            guard let jsonStr = String(data: data, encoding: .utf8), !jsonStr.isEmpty else { return [] }
            guard let jsonData = jsonStr.data(using: .utf8),
                  let json = try JSONSerialization.jsonObject(with: jsonData) as? [String: Any],
                  let entries = json["entries"] as? [[String: Any]] else { return [] }
            
            var paths: [String] = []
            for entry in entries {
                if let uriStr = entry["folderUri"] as? String ?? entry["fileUri"] as? String,
                   let url = URL(string: uriStr), url.isFileURL {
                    paths.append(url.path)
                } else if let ws = entry["workspace"] as? [String: Any],
                          let configPath = ws["configPath"] as? String,
                          let url = URL(string: configPath), url.isFileURL {
                    paths.append(url.path)
                }
            }
            return paths
        } catch {
            return []
        }
    }
    
    public static func shortenPath(_ path: String) -> String {
        let home = NSHomeDirectory()
        if path.hasPrefix(home) {
            let relative = path.dropFirst(home.count)
            return "~" + relative
        }
        return path
    }
    
    public static func openPath(_ path: String, bundleIdentifier: String, appName: String) {
        let fileURL = URL(fileURLWithPath: path)
        guard FileManager.default.fileExists(atPath: path) else { return }
        
        if let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) {
            let config = NSWorkspace.OpenConfiguration()
            config.activates = true
            NSWorkspace.shared.open([fileURL], withApplicationAt: appURL, configuration: config) { (_, error) in
                if let error = error {
                    print("\(appName): Error opening via LaunchServices: \(error.localizedDescription)")
                    NSWorkspace.shared.open(fileURL)
                }
            }
        } else {
            NSWorkspace.shared.open(fileURL)
        }
    }
}
