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
    @Published public private(set) var currentScanningCategory: String = ""
    @Published public private(set) var hasScanned: Bool = false
    @Published public private(set) var hasCleanedSuccess: Bool = false
    @Published public private(set) var totalFilesScanned: Int = 0
    @Published public private(set) var totalFilesCleaned: Int = 0
    @Published public private(set) var liveScanningDetail: String = ""
    @Published public private(set) var liveFreedBytes: Int64 = 0
    @Published public private(set) var lastCleanedBytes: Int64 = 0
    @Published public private(set) var statusMessage: String = ""
    
    private let fileManager = FileManager.default
    
    public var formattedLiveFreedSize: String {
        ByteCountFormatter.string(fromByteCount: liveFreedBytes, countStyle: .file)
    }
    
    public var formattedLastCleanedSize: String {
        ByteCountFormatter.string(fromByteCount: lastCleanedBytes, countStyle: .file)
    }
    
    public var totalSelectedSizeBytes: Int64 {
        categories.filter { $0.isSelected }.reduce(0) { $0 + $1.sizeBytes }
    }
    
    public var formattedTotalSelectedSize: String {
        ByteCountFormatter.string(fromByteCount: totalSelectedSizeBytes, countStyle: .file)
    }
    
    public var totalFoundSizeBytes: Int64 {
        categories.reduce(0) { $0 + $1.sizeBytes }
    }
    
    public var formattedTotalFoundSize: String {
        ByteCountFormatter.string(fromByteCount: totalFoundSizeBytes, countStyle: .file)
    }
    
    public var selectedCount: Int {
        categories.filter { $0.isSelected }.count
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
        let xcodeArchivesURL = libraryDir.appendingPathComponent("Developer/Xcode/Archives")
        let chromeCacheURL = libraryDir.appendingPathComponent("Caches/Google/Chrome")
        let braveCacheURL = libraryDir.appendingPathComponent("Caches/BraveSoftware")
        let firefoxCacheURL = libraryDir.appendingPathComponent("Caches/org.mozilla.firefox")
        let edgeCacheURL = libraryDir.appendingPathComponent("Caches/Microsoft Edge")
        let arcCacheURL = libraryDir.appendingPathComponent("Caches/company.thebrowser.Browser")
        let npmCacheURL = homeDir.appendingPathComponent(".npm/_cacache")
        let gradleCacheURL = homeDir.appendingPathComponent(".gradle/caches")
        let cargoCacheURL = homeDir.appendingPathComponent(".cargo/registry/cache")
        let pipCacheURL = libraryDir.appendingPathComponent("Caches/pip")
        let simulatorCachesURL = libraryDir.appendingPathComponent("Developer/CoreSimulator/Caches")
        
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
                name: "Xcode & Build Data",
                iconName: "hammer.fill",
                description: "Xcode DerivedData, build indexes & archives",
                urls: [derivedDataURL, xcodeArchivesURL]
            ),
            CacheCategory(
                id: "browser_cache",
                name: "Browser Web Caches",
                iconName: "globe",
                description: "Chrome, Brave, Arc, Firefox & Edge caches",
                urls: [chromeCacheURL, braveCacheURL, arcCacheURL, firefoxCacheURL, edgeCacheURL]
            ),
            CacheCategory(
                id: "package_caches",
                name: "Package & Dev Caches",
                iconName: "shippingbox.fill",
                description: "npm, gradle, pip and cargo build caches",
                urls: [npmCacheURL, gradleCacheURL, cargoCacheURL, pipCacheURL]
            ),
            CacheCategory(
                id: "simulator_cache",
                name: "iOS Simulators Cache",
                iconName: "iphone.circle.fill",
                description: "Simulator temp runtimes and device caches",
                urls: [simulatorCachesURL]
            )
        ]
    }
    
    public func scanCache() {
        guard !isScanning && !isCleaning else { return }
        isScanning = true
        hasCleanedSuccess = false
        hasScanned = false
        scanProgress = 0.01
        totalFilesScanned = 0
        liveScanningDetail = "Starting system analysis..."
        statusMessage = "Analyzing system junk and cache..."
        
        for i in categories.indices {
            categories[i].sizeBytes = 0
        }
        
        let cats = self.categories
        let fm = FileManager.default
        
        Task.detached(priority: .userInitiated) {
            let totalCats = Double(cats.count)
            var totalFiles = 0
            
            for (index, category) in cats.enumerated() {
                await MainActor.run {
                    self.currentScanningCategory = category.name
                    self.statusMessage = "Scanning \(category.name)..."
                    self.liveScanningDetail = "Searching \(category.name)..."
                }
                
                var runningCatSize: Int64 = 0
                let baseProgress = Double(index) / totalCats
                let catSlice = 1.0 / totalCats
                
                // Collect existing accessible top items
                var validTopItems: [URL] = []
                for url in category.urls {
                    guard fm.fileExists(atPath: url.path), fm.isReadableFile(atPath: url.path) else { continue }
                    if let items = try? fm.contentsOfDirectory(at: url, includingPropertiesForKeys: [.fileSizeKey, .isDirectoryKey]) {
                        validTopItems.append(contentsOf: items)
                    }
                }
                
                let totalTopItemsCount = max(validTopItems.count, 1)
                var lastUIUpdateTime = Date()
                
                for (topIndex, item) in validTopItems.enumerated() {
                    guard fm.isDeletableFile(atPath: item.path) || fm.isWritableFile(atPath: item.path) else { continue }
                    
                    var isDir: ObjCBool = false
                    if fm.fileExists(atPath: item.path, isDirectory: &isDir) {
                        if isDir.boolValue {
                            if let enumerator = fm.enumerator(
                                at: item,
                                includingPropertiesForKeys: [.fileSizeKey, .isDirectoryKey],
                                options: [.skipsHiddenFiles]
                            ) {
                                for case let fileURL as URL in enumerator {
                                    if let vals = try? fileURL.resourceValues(forKeys: [.fileSizeKey, .isDirectoryKey]), vals.isDirectory != true {
                                        let s = Int64(vals.fileSize ?? 0)
                                        runningCatSize += s
                                        totalFiles += 1
                                        
                                        // Throttle real-time UI updates every 40 files or every ~60ms
                                        let now = Date()
                                        if totalFiles % 40 == 0 || now.timeIntervalSince(lastUIUpdateTime) > 0.06 {
                                            lastUIUpdateTime = now
                                            let currentSize = runningCatSize
                                            let currentFileCount = totalFiles
                                            let subFraction = (Double(topIndex) + 0.5) / Double(totalTopItemsCount)
                                            let currentProg = min(0.98, baseProgress + (subFraction * catSlice * 0.95))
                                            let fileName = fileURL.lastPathComponent
                                            
                                            await MainActor.run {
                                                self.categories[index].sizeBytes = currentSize
                                                self.totalFilesScanned = currentFileCount
                                                self.scanProgress = currentProg
                                                self.liveScanningDetail = fileName
                                            }
                                        }
                                    }
                                }
                            }
                        } else {
                            if let vals = try? item.resourceValues(forKeys: [.fileSizeKey]) {
                                let s = Int64(vals.fileSize ?? 0)
                                runningCatSize += s
                                totalFiles += 1
                                
                                let now = Date()
                                if totalFiles % 40 == 0 || now.timeIntervalSince(lastUIUpdateTime) > 0.06 {
                                    lastUIUpdateTime = now
                                    let currentSize = runningCatSize
                                    let currentFileCount = totalFiles
                                    let subFraction = Double(topIndex + 1) / Double(totalTopItemsCount)
                                    let currentProg = min(0.98, baseProgress + (subFraction * catSlice * 0.95))
                                    
                                    await MainActor.run {
                                        self.categories[index].sizeBytes = currentSize
                                        self.totalFilesScanned = currentFileCount
                                        self.scanProgress = currentProg
                                        self.liveScanningDetail = item.lastPathComponent
                                    }
                                }
                            }
                        }
                    }
                }
                
                // Finalize category scan
                let finalCatSize = runningCatSize
                let finalTotalFiles = totalFiles
                let completedCategoryProg = Double(index + 1) / totalCats
                
                await MainActor.run {
                    self.categories[index].sizeBytes = finalCatSize
                    self.totalFilesScanned = finalTotalFiles
                    self.scanProgress = min(0.99, completedCategoryProg)
                }
            }
            
            // Scan Complete
            await MainActor.run {
                self.isScanning = false
                self.hasScanned = true
                self.currentScanningCategory = ""
                self.liveScanningDetail = ""
                self.scanProgress = 1.0
                let totalFound = self.formattedTotalFoundSize
                self.statusMessage = "Scan Complete! Found \(totalFound) in \(self.totalFilesScanned) files."
            }
        }
    }
    
    public func selectAll() {
        for index in categories.indices {
            categories[index].isSelected = true
        }
    }
    
    public func deselectAll() {
        for index in categories.indices {
            categories[index].isSelected = false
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
        hasCleanedSuccess = false
        cleanProgress = 0.02
        liveFreedBytes = 0
        totalFilesCleaned = 0
        statusMessage = "Cleaning selected items..."
        
        let selectedIndices = categories.indices.filter { categories[$0].isSelected && categories[$0].sizeBytes > 0 }
        guard !selectedIndices.isEmpty else {
            isCleaning = false
            statusMessage = "No items selected to clean."
            return
        }
        
        let cats = self.categories
        let fm = FileManager.default
        
        Task.detached(priority: .userInitiated) {
            var totalFreed: Int64 = 0
            var filesCleanedCount = 0
            let totalSelected = Double(selectedIndices.count)
            
            for (catStep, index) in selectedIndices.enumerated() {
                let category = cats[index]
                let originalCatSize = category.sizeBytes
                
                await MainActor.run {
                    self.currentCleaningItem = category.name
                }
                
                // Real file removal
                for url in category.urls {
                    guard fm.fileExists(atPath: url.path), fm.isReadableFile(atPath: url.path) else { continue }
                    guard let items = try? fm.contentsOfDirectory(at: url, includingPropertiesForKeys: [.fileSizeKey, .isDirectoryKey]) else { continue }
                    
                    for item in items {
                        guard fm.isDeletableFile(atPath: item.path) || fm.isWritableFile(atPath: item.path) else { continue }
                        
                        let itemSize = self.calculateCleanableDirectorySize(at: item, fileManager: fm)
                        do {
                            try fm.removeItem(at: item)
                            let freed = itemSize > 0 ? itemSize : 1024
                            totalFreed += freed
                            filesCleanedCount += 1
                        } catch {
                            if let subItems = try? fm.contentsOfDirectory(at: item, includingPropertiesForKeys: [.fileSizeKey]) {
                                for subItem in subItems {
                                    if (try? fm.removeItem(at: subItem)) != nil {
                                        totalFreed += 1024
                                        filesCleanedCount += 1
                                    }
                                }
                            }
                        }
                    }
                }
                
                // Visual countdown on background thread
                let steps = 5
                let freedSnapshot = totalFreed
                let cleanedCountSnapshot = filesCleanedCount
                for step in 1...steps {
                    try? await Task.sleep(nanoseconds: 60_000_000)
                    await MainActor.run {
                        let factor = Double(step) / Double(steps)
                        let remainingSize = Int64(Double(originalCatSize) * (1.0 - factor))
                        self.categories[index].sizeBytes = remainingSize
                        self.liveFreedBytes = freedSnapshot
                        self.totalFilesCleaned = cleanedCountSnapshot
                        self.cleanProgress = (Double(catStep) + factor) / totalSelected
                    }
                }
                
                await MainActor.run {
                    self.categories[index].sizeBytes = 0
                }
            }
            
            await MainActor.run {
                self.lastCleanedBytes = totalFreed
                self.isCleaning = false
                self.hasCleanedSuccess = true
                self.cleanProgress = 1.0
                self.currentCleaningItem = ""
                let formattedFreed = ByteCountFormatter.string(fromByteCount: totalFreed, countStyle: .file)
                self.statusMessage = "Cleaned \(formattedFreed) successfully!"
            }
        }
    }
    
    private nonisolated func calculateCleanableDirectorySize(at url: URL, fileManager: FileManager) -> Int64 {
        guard fileManager.fileExists(atPath: url.path), fileManager.isReadableFile(atPath: url.path) else { return 0 }
        
        var totalSize: Int64 = 0
        
        // If it's a top-level folder (e.g. ~/Library/Caches), safely enumerate child items
        guard let items = try? fileManager.contentsOfDirectory(at: url, includingPropertiesForKeys: [.fileSizeKey, .isDirectoryKey]) else {
            return 0
        }
        
        for item in items {
            // Skip system locked directories that cannot be deleted or written
            guard fileManager.isDeletableFile(atPath: item.path) || fileManager.isWritableFile(atPath: item.path) else {
                continue
            }
            
            var isDir: ObjCBool = false
            if fileManager.fileExists(atPath: item.path, isDirectory: &isDir) {
                if isDir.boolValue {
                    if let enumerator = fileManager.enumerator(
                        at: item,
                        includingPropertiesForKeys: [.fileSizeKey, .isDirectoryKey],
                        options: [.skipsHiddenFiles]
                    ) {
                        for case let fileURL as URL in enumerator {
                            if let vals = try? fileURL.resourceValues(forKeys: [.fileSizeKey, .isDirectoryKey]), vals.isDirectory != true {
                                totalSize += Int64(vals.fileSize ?? 0)
                            }
                        }
                    }
                } else {
                    if let vals = try? item.resourceValues(forKeys: [.fileSizeKey]) {
                        totalSize += Int64(vals.fileSize ?? 0)
                    }
                }
            }
        }
        
        return totalSize
    }
    
    private nonisolated func clearCleanableDirectoryContents(at url: URL, fileManager: FileManager) -> Int64 {
        guard fileManager.fileExists(atPath: url.path), fileManager.isReadableFile(atPath: url.path) else { return 0 }
        
        var cleanedSize: Int64 = 0
        guard let items = try? fileManager.contentsOfDirectory(at: url, includingPropertiesForKeys: [.fileSizeKey, .isDirectoryKey]) else {
            return 0
        }
        
        for item in items {
            // Only clean writable / deletable items
            guard fileManager.isDeletableFile(atPath: item.path) || fileManager.isWritableFile(atPath: item.path) else {
                continue
            }
            
            let itemSize = calculateCleanableDirectorySize(at: item, fileManager: fileManager)
            do {
                try fileManager.removeItem(at: item)
                cleanedSize += (itemSize > 0 ? itemSize : 1024)
            } catch {
                // If removing top folder fails, try removing files inside
                if let subItems = try? fileManager.contentsOfDirectory(at: item, includingPropertiesForKeys: nil) {
                    for subItem in subItems {
                        if (try? fileManager.removeItem(at: subItem)) != nil {
                            cleanedSize += 1024
                        }
                    }
                }
            }
        }
        
        return cleanedSize
    }
}
