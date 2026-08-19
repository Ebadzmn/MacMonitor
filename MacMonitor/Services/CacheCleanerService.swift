//
//  CacheCleanerService.swift
//  MacMonitor
//

import Foundation
import Combine

public struct CacheCategory: Identifiable, Equatable {
    public let id: String
    public let name: String
    public let iconName: String
    public let description: String
    public let urls: [URL]
    public var sizeBytes: Int64
    public var isSelected: Bool
    
    public var formattedSize: String {
        ByteCountFormatter.string(fromByteCount: sizeBytes, countStyle: .file)
    }
    
    public init(id: String, name: String, iconName: String, description: String, urls: [URL], sizeBytes: Int64 = 0, isSelected: Bool = true) {
        self.id = id
        self.name = name
        self.iconName = iconName
        self.description = description
        self.urls = urls
        self.sizeBytes = sizeBytes
        self.isSelected = isSelected
    }
}

@MainActor
public final class CacheCleanerService: ObservableObject {
    @Published public private(set) var categories: [CacheCategory] = []
    @Published public private(set) var isScanning: Bool = false
    @Published public private(set) var isCleaning: Bool = false
    @Published public private(set) var scanProgress: Double = 0.0 // 0.0 to 1.0
    @Published public private(set) var cleanProgress: Double = 0.0 // 0.0 to 1.0
    @Published public private(set) var currentCleaningItem: String = ""
    @Published public private(set) var lastCleanedBytes: Int64 = 0
    @Published public private(set) var statusMessage: String = ""
    
    private let fileManager = FileManager.default
    
    public var totalSelectedSizeBytes: Int64 {
        categories.filter { $0.isSelected }.reduce(0) { $0 + $1.sizeBytes }
    }
    
    public var formattedTotalSelectedSize: String {
        ByteCountFormatter.string(fromByteCount: totalSelectedSizeBytes, countStyle: .file)
    }
    
    public init() {
        setupDefaultCategories()
    }
    
    private func setupDefaultCategories() {
        let homeDir = fileManager.homeDirectoryForCurrentUser
        let libraryDir = homeDir.appendingPathComponent("Library")
        
        let cachesURL = libraryDir.appendingPathComponent("Caches")
        let logsURL = libraryDir.appendingPathComponent("Logs")
        let derivedDataURL = libraryDir.appendingPathComponent("Developer/Xcode/DerivedData")
        let safariCacheURL = libraryDir.appendingPathComponent("Caches/com.apple.Safari")
        let chromeCacheURL = libraryDir.appendingPathComponent("Caches/Google/Chrome")
        let trashURL = homeDir.appendingPathComponent(".Trash")
        
        self.categories = [
            CacheCategory(
                id: "user_caches",
                name: "Application Caches",
                iconName: "archivebox.fill",
                description: "Temporary app cache files from ~/Library/Caches",
                urls: [cachesURL]
            ),
            CacheCategory(
                id: "system_logs",
                name: "System & App Logs",
                iconName: "doc.plaintext.fill",
                description: "App log files from ~/Library/Logs",
                urls: [logsURL]
            ),
            CacheCategory(
                id: "xcode_deriveddata",
                name: "Xcode Derived Data",
                iconName: "hammer.fill",
                description: "Xcode build caches and index data",
                urls: [derivedDataURL]
            ),
            CacheCategory(
                id: "browser_cache",
                name: "Browser Cache",
                iconName: "globe",
                description: "Safari & Chrome web caches",
                urls: [safariCacheURL, chromeCacheURL]
            ),
            CacheCategory(
                id: "trash_bin",
                name: "Trash Bin",
                iconName: "trash.fill",
                description: "Files currently in your Trash folder",
                urls: [trashURL]
            )
        ]
    }
    
    public func scanCache() {
        guard !isScanning && !isCleaning else { return }
        isScanning = true
        scanProgress = 0.0
        statusMessage = "Scanning system cache..."
        
        Task {
            let totalCats = Double(self.categories.count)
            for index in self.categories.indices {
                let category = self.categories[index]
                var totalSize: Int64 = 0
                
                for url in category.urls {
                    let dirSize = await Task.detached(priority: .utility) {
                        self.calculateDirectorySize(at: url, fileManager: FileManager.default)
                    }.value
                    totalSize += dirSize
                }
                
                self.categories[index].sizeBytes = totalSize
                self.scanProgress = Double(index + 1) / totalCats
                // Short sleep for smooth real-time visual count update
                try? await Task.sleep(nanoseconds: 80_000_000)
            }
            
            self.isScanning = false
            self.scanProgress = 1.0
            self.statusMessage = "Scan completed."
        }
    }
    
    public func toggleCategory(id: String) {
        if let index = categories.firstIndex(where: { $0.id == id }) {
            categories[index].isSelected.toggle()
        }
    }
    
    public func cleanSelectedCache() {
        guard !isScanning && !isCleaning else { return }
        isCleaning = true
        cleanProgress = 0.0
        statusMessage = "Cleaning selected items..."
        
        let selectedCategories = categories.filter { $0.isSelected && $0.sizeBytes > 0 }
        guard !selectedCategories.isEmpty else {
            isCleaning = false
            statusMessage = "No items selected to clean."
            return
        }
        
        Task {
            var freedBytes: Int64 = 0
            let totalSelected = Double(selectedCategories.count)
            var processedCount = 0.0
            
            for index in self.categories.indices {
                guard self.categories[index].isSelected else { continue }
                let categoryName = self.categories[index].name
                self.currentCleaningItem = categoryName
                
                for url in self.categories[index].urls {
                    let cleaned = await Task.detached(priority: .userInitiated) {
                        self.clearDirectoryContents(at: url, fileManager: FileManager.default)
                    }.value
                    freedBytes += cleaned
                }
                
                // Realtime update size to 0 as it gets cleaned
                self.categories[index].sizeBytes = 0
                processedCount += 1.0
                self.cleanProgress = processedCount / totalSelected
                
                // Small sleep for user visual progress feedback
                try? await Task.sleep(nanoseconds: 120_000_000)
            }
            
            self.lastCleanedBytes = freedBytes
            self.isCleaning = false
            self.cleanProgress = 1.0
            self.currentCleaningItem = ""
            let formattedFreed = ByteCountFormatter.string(fromByteCount: freedBytes, countStyle: .file)
            self.statusMessage = "Cleaned \(formattedFreed) successfully!"
        }
    }
    
    private nonisolated func calculateDirectorySize(at url: URL, fileManager: FileManager) -> Int64 {
        guard fileManager.fileExists(atPath: url.path) else { return 0 }
        
        var totalSize: Int64 = 0
        guard let enumerator = fileManager.enumerator(
            at: url,
            includingPropertiesForKeys: [.fileSizeKey, .isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else { return 0 }
        
        for case let fileURL as URL in enumerator {
            do {
                let resourceValues = try fileURL.resourceValues(forKeys: [.fileSizeKey, .isDirectoryKey])
                if resourceValues.isDirectory != true {
                    totalSize += Int64(resourceValues.fileSize ?? 0)
                }
            } catch {
                continue
            }
        }
        
        return totalSize
    }
    
    private nonisolated func clearDirectoryContents(at url: URL, fileManager: FileManager) -> Int64 {
        guard fileManager.fileExists(atPath: url.path) else { return 0 }
        
        var cleanedSize: Int64 = 0
        do {
            let itemURLs = try fileManager.contentsOfDirectory(at: url, includingPropertiesForKeys: [.fileSizeKey, .isDirectoryKey])
            for itemURL in itemURLs {
                let size = calculateDirectorySize(at: itemURL, fileManager: fileManager)
                try? fileManager.removeItem(at: itemURL)
                cleanedSize += size
            }
        } catch {
            print("Failed to clean directory at \(url.path): \(error)")
        }
        
        return cleanedSize
    }
}
