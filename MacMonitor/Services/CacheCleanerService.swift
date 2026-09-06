import Foundation
import Combine
import AppKit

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
    @Published public private(set) var runningAppWarning: String? = nil
    
    private let fileManager = FileManager.default
    
    // Critical macOS system bundles in ~/Library/Caches that must NEVER be deleted
    public static let protectedSystemCaches: Set<String> = [
        "CloudKit",
        "GeoServices",
        "FamilyCircle",
        "com.apple.HomeKit",
        "com.apple.Safari",
        "com.apple.Safari.SafeBrowsing",
        "com.apple.Spotlight",
        "com.apple.akd",
        "com.apple.ap.adprivacyd",
        "com.apple.appstoreagent",
        "com.apple.containermanagerd",
        "com.apple.dataaccess.dataaccessd",
        "com.apple.duetexpertd",
        "com.apple.feedbacklogger",
        "com.apple.geoanalyticsd",
        "com.apple.helpd",
        "com.apple.homed",
        "com.apple.nsurlsessiond",
        "com.apple.parsecd",
        "com.apple.storekitagent",
        "com.apple.tipsd",
        "com.apple.nsservicescache.plist",
        "com.apple.siri.bundleservicecache.plist",
        "com.apple.siri.findmy.syncdevicedata.json"
    ]
    
    // Sub-caches explicitly handled by separate dedicated categories (prevents double-counting)
    public static let dedicatedCachesInUserLibrary: Set<String> = [
        "Google",
        "BraveSoftware",
        "company.thebrowser.Browser",
        "org.mozilla.firefox",
        "Microsoft Edge",
        "pip",
        "com.apple.dt.Xcode"
    ]
    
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
        let xcodeDeviceSupportURL = libraryDir.appendingPathComponent("Developer/Xcode/iOS DeviceSupport")
        let simulatorDevicesURL = libraryDir.appendingPathComponent("Developer/CoreSimulator/Devices")
        let simulatorCachesURL = libraryDir.appendingPathComponent("Developer/CoreSimulator/Caches")
        let claudeVMBundlesURL = libraryDir.appendingPathComponent("Application Support/Claude-3p/vm_bundles")
        let androidAVDURL = homeDir.appendingPathComponent(".android/avd")
        let androidCacheURL = homeDir.appendingPathComponent(".android/cache")
        let chromeCacheURL = libraryDir.appendingPathComponent("Caches/Google/Chrome")
        let braveCacheURL = libraryDir.appendingPathComponent("Caches/BraveSoftware")
        let firefoxCacheURL = libraryDir.appendingPathComponent("Caches/org.mozilla.firefox")
        let edgeCacheURL = libraryDir.appendingPathComponent("Caches/Microsoft Edge")
        let arcCacheURL = libraryDir.appendingPathComponent("Caches/company.thebrowser.Browser")
        let npmCacheURL = homeDir.appendingPathComponent(".npm")
        let gradleCacheURL = homeDir.appendingPathComponent(".gradle/caches")
        let cargoCacheURL = homeDir.appendingPathComponent(".cargo/registry/cache")
        let pipCacheURL = libraryDir.appendingPathComponent("Caches/pip")
        let homebrewCacheURL = libraryDir.appendingPathComponent("Caches/Homebrew")
        let cocoapodsCacheURL = libraryDir.appendingPathComponent("Caches/CocoaPods")
        let thumbnailCacheURL = libraryDir.appendingPathComponent("Caches/com.apple.QuickLook.thumbnailcache")
        
        self.categories = [
            CacheCategory(
                id: "user_caches",
                name: "Application Caches",
                iconName: "archivebox.fill",
                description: "App caches from ~/Library/Caches (excluding system services)",
                urls: [cachesURL]
            ),
            CacheCategory(
                id: "system_logs",
                name: "System & App Logs",
                iconName: "doc.plaintext.fill",
                description: "Crash & diagnostic logs from ~/Library/Logs",
                urls: [logsURL]
            ),
            CacheCategory(
                id: "xcode_deriveddata",
                name: "Xcode Build & Archives",
                iconName: "hammer.fill",
                description: "Xcode DerivedData, intermediate builds & product archives",
                urls: [derivedDataURL, xcodeArchivesURL]
            ),
            CacheCategory(
                id: "xcode_device_support",
                name: "Xcode iOS DeviceSupport",
                iconName: "applewatch.and.arrow.forward",
                description: "Legacy iOS device debug symbols & runtime support",
                urls: [xcodeDeviceSupportURL]
            ),
            CacheCategory(
                id: "simulator_cache",
                name: "iOS Simulator Devices",
                iconName: "iphone.circle.fill",
                description: "Old iOS simulator device containers & runtime caches",
                urls: [simulatorDevicesURL, simulatorCachesURL]
            ),
            CacheCategory(
                id: "claude_vm_bundles",
                name: "Claude Desktop VM Caches",
                iconName: "cpu.fill",
                description: "Claude Desktop local virtual machine bundles (~11 GB)",
                urls: [claudeVMBundlesURL],
                isSelected: false // Safe default: opt-in by user
            ),
            CacheCategory(
                id: "android_studio_caches",
                name: "Android Virtual Devices (AVD)",
                iconName: "candybarphone",
                description: "Android Studio emulator images & build cache (~8 GB)",
                urls: [androidAVDURL, androidCacheURL],
                isSelected: false // Safe default: opt-in by user
            ),
            CacheCategory(
                id: "browser_cache",
                name: "Browser Web Caches",
                iconName: "globe",
                description: "Chrome, Brave, Arc, Firefox & Edge web caches",
                urls: [chromeCacheURL, braveCacheURL, arcCacheURL, firefoxCacheURL, edgeCacheURL]
            ),
            CacheCategory(
                id: "package_caches",
                name: "Package & Dev Caches",
                iconName: "shippingbox.fill",
                description: "npm, CocoaPods, gradle, pip, cargo & Homebrew caches",
                urls: [npmCacheURL, gradleCacheURL, cargoCacheURL, pipCacheURL, homebrewCacheURL, cocoapodsCacheURL]
            ),
            CacheCategory(
                id: "thumbnail_cache",
                name: "QuickLook Thumbnails",
                iconName: "photo.stack.fill",
                description: "macOS QuickLook thumbnail & icon preview cache",
                urls: [thumbnailCacheURL]
            )
        ]
    }
    
    public func scanCache() {
        guard !isScanning && !isCleaning else { return }
        isScanning = true
        hasCleanedSuccess = false
        hasScanned = false
        scanProgress = 0.05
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
                let catProgressStart = Double(index) / totalCats
                let catSlice = 1.0 / totalCats
                
                await MainActor.run {
                    self.currentScanningCategory = category.name
                    self.statusMessage = "Scanning \(category.name)..."
                    self.liveScanningDetail = "Searching \(category.name)..."
                    self.scanProgress = max(self.scanProgress, catProgressStart + 0.02)
                }
                
                // Allow UI thread to breathe and render the newly active scanning category
                try? await Task.sleep(nanoseconds: 35_000_000) // 35ms pacing
                
                var runningCatSize: Int64 = 0
                
                // Collect valid candidate top items for this category
                var validTopItems: [URL] = []
                for url in category.urls {
                    guard fm.fileExists(atPath: url.path), fm.isReadableFile(atPath: url.path) else { continue }
                    
                    if let items = try? fm.contentsOfDirectory(at: url, includingPropertiesForKeys: [.fileSizeKey, .isDirectoryKey]) {
                        for item in items {
                            let itemName = item.lastPathComponent
                            
                            // If this is ~/Library/Caches, exclude protected system services and dedicated categories
                            if category.id == "user_caches" {
                                if CacheCleanerService.protectedSystemCaches.contains(itemName) {
                                    continue
                                }
                                if CacheCleanerService.dedicatedCachesInUserLibrary.contains(itemName) {
                                    continue
                                }
                            }
                            
                            validTopItems.append(item)
                        }
                    }
                }
                
                let totalTopItemsCount = max(validTopItems.count, 1)
                var lastUIUpdateTime = Date()
                
                for (topIndex, item) in validTopItems.enumerated() {
                    guard fm.isReadableFile(atPath: item.path) else { continue }
                    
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
                                        
                                        let now = Date()
                                        if totalFiles % 25 == 0 || now.timeIntervalSince(lastUIUpdateTime) > 0.04 {
                                            lastUIUpdateTime = now
                                            let currentSize = runningCatSize
                                            let currentFileCount = totalFiles
                                            let subFraction = (Double(topIndex) + 0.5) / Double(totalTopItemsCount)
                                            let currentProg = min(0.98, catProgressStart + (subFraction * catSlice * 0.95))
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
                                if totalFiles % 25 == 0 || now.timeIntervalSince(lastUIUpdateTime) > 0.04 {
                                    lastUIUpdateTime = now
                                    let currentSize = runningCatSize
                                    let currentFileCount = totalFiles
                                    let subFraction = Double(topIndex + 1) / Double(totalTopItemsCount)
                                    let currentProg = min(0.98, catProgressStart + (subFraction * catSlice * 0.95))
                                    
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
                    self.scanProgress = min(0.98, completedCategoryProg)
                }
                
                // Slight breather between category transitions for smooth animated progress
                try? await Task.sleep(nanoseconds: 30_000_000) // 30ms
            }
            
            // Smooth finish to 100%
            await MainActor.run {
                self.scanProgress = 1.0
            }
            try? await Task.sleep(nanoseconds: 80_000_000) // 80ms before concluding
            
            // Scan Complete
            await MainActor.run {
                self.isScanning = false
                self.hasScanned = true
                self.currentScanningCategory = ""
                self.liveScanningDetail = ""
                self.scanProgress = 1.0
                let totalFound = self.formattedTotalFoundSize
                self.statusMessage = "Scan Complete! Found \(totalFound) in \(self.totalFilesScanned) files."
                self.checkRunningApplications()
            }
        }
    }
    
    public func checkRunningApplications() {
        let runningApps = NSWorkspace.shared.runningApplications
        let targetBundleIDs: [String: String] = [
            "com.apple.dt.Xcode": "Xcode",
            "com.google.Chrome": "Google Chrome",
            "com.brave.Browser": "Brave Browser",
            "company.thebrowser.Browser": "Arc",
            "org.mozilla.firefox": "Firefox",
            "com.microsoft.edgemac": "Microsoft Edge",
            "com.anthropic.claudedesktop": "Claude",
            "com.google.android.studio": "Android Studio"
        ]
        
        var detected: [String] = []
        for app in runningApps {
            if let bundleID = app.bundleIdentifier, let appName = targetBundleIDs[bundleID] {
                detected.append(appName)
            }
        }
        
        if !detected.isEmpty {
            self.runningAppWarning = "Active: \(detected.joined(separator: ", ")). Close them for thorough cache removal."
        } else {
            self.runningAppWarning = nil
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
        cleanProgress = 0.05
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
            var grandTotalFreed: Int64 = 0
            var grandTotalFilesCleaned = 0
            let totalSelected = Double(selectedIndices.count)
            
            for (catStep, index) in selectedIndices.enumerated() {
                let category = cats[index]
                let baseCleanProg = Double(catStep) / totalSelected
                
                await MainActor.run {
                    self.currentCleaningItem = category.name
                    self.statusMessage = "Cleaning \(category.name)..."
                    self.cleanProgress = max(self.cleanProgress, baseCleanProg + 0.02)
                }
                
                try? await Task.sleep(nanoseconds: 30_000_000) // 30ms
                
                var categoryFreedBytes: Int64 = 0
                var categoryFilesCleaned = 0
                
                for url in category.urls {
                    guard fm.fileExists(atPath: url.path), fm.isReadableFile(atPath: url.path) else { continue }
                    guard let items = try? fm.contentsOfDirectory(at: url, includingPropertiesForKeys: [.fileSizeKey, .isDirectoryKey]) else { continue }
                    
                    for item in items {
                        let itemName = item.lastPathComponent
                        
                        // Protect system caches and separated categories if cleaning general user caches
                        if category.id == "user_caches" {
                            if CacheCleanerService.protectedSystemCaches.contains(itemName) {
                                continue
                            }
                            if CacheCleanerService.dedicatedCachesInUserLibrary.contains(itemName) {
                                continue
                            }
                        }
                        
                        let result = self.safelyRemoveItemOrContents(at: item, fileManager: fm)
                        categoryFreedBytes += result.freedBytes
                        categoryFilesCleaned += result.filesCount
                        grandTotalFreed += result.freedBytes
                        grandTotalFilesCleaned += result.filesCount
                        
                        let currentFreedSnap = grandTotalFreed
                        let currentCleanedSnap = grandTotalFilesCleaned
                        
                        await MainActor.run {
                            self.liveFreedBytes = currentFreedSnap
                            self.totalFilesCleaned = currentCleanedSnap
                        }
                    }
                }
                
                let finalCategoryRemaining = max(0, category.sizeBytes - categoryFreedBytes)
                let completedFraction = Double(catStep + 1) / totalSelected
                
                await MainActor.run {
                    self.categories[index].sizeBytes = finalCategoryRemaining
                    self.cleanProgress = min(0.98, completedFraction)
                }
                
                try? await Task.sleep(nanoseconds: 30_000_000) // 30ms
            }
            
            await MainActor.run {
                self.cleanProgress = 1.0
            }
            try? await Task.sleep(nanoseconds: 60_000_000) // 60ms
            
            let finalCleanedBytes = grandTotalFreed
            let finalFilesCount = grandTotalFilesCleaned
            
            await MainActor.run {
                self.lastCleanedBytes = finalCleanedBytes
                self.totalFilesCleaned = finalFilesCount
                self.isCleaning = false
                self.hasCleanedSuccess = true
                self.cleanProgress = 1.0
                self.currentCleaningItem = ""
                let formattedFreed = ByteCountFormatter.string(fromByteCount: finalCleanedBytes, countStyle: .file)
                self.statusMessage = "Cleaned \(formattedFreed) across \(finalFilesCount) files successfully!"
                self.checkRunningApplications()
            }
        }
    }
    
    /// Safely cleans a target item or recursively unlinks its files, returning accurate freed bytes and file count.
    private nonisolated func safelyRemoveItemOrContents(at url: URL, fileManager: FileManager) -> (freedBytes: Int64, filesCount: Int) {
        var isDir: ObjCBool = false
        guard fileManager.fileExists(atPath: url.path, isDirectory: &isDir) else { return (0, 0) }
        
        // Single File
        if !isDir.boolValue {
            let size = (try? url.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0
            do {
                try fileManager.removeItem(at: url)
                return (Int64(size), 1)
            } catch {
                return (0, 0)
            }
        }
        
        // Directory: First attempt to calculate exact size and delete top level
        let (dirSize, dirFileCount) = calculateDetailedDirectoryStats(at: url, fileManager: fileManager)
        
        do {
            try fileManager.removeItem(at: url)
            return (dirSize, max(dirFileCount, 1))
        } catch {
            // Top directory removal locked (e.g. active process holds folder lock), remove inner files individually
            var innerFreed: Int64 = 0
            var innerCount: Int = 0
            
            if let subItems = try? fileManager.contentsOfDirectory(at: url, includingPropertiesForKeys: [.fileSizeKey, .isDirectoryKey]) {
                for subItem in subItems {
                    let subResult = safelyRemoveItemOrContents(at: subItem, fileManager: fileManager)
                    innerFreed += subResult.freedBytes
                    innerCount += subResult.filesCount
                }
            }
            return (innerFreed, innerCount)
        }
    }
    
    private nonisolated func calculateDetailedDirectoryStats(at url: URL, fileManager: FileManager) -> (sizeBytes: Int64, filesCount: Int) {
        var totalSize: Int64 = 0
        var totalFiles = 0
        
        guard let enumerator = fileManager.enumerator(
            at: url,
            includingPropertiesForKeys: [.fileSizeKey, .isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else {
            return (0, 0)
        }
        
        for case let fileURL as URL in enumerator {
            if let vals = try? fileURL.resourceValues(forKeys: [.fileSizeKey, .isDirectoryKey]), vals.isDirectory != true {
                totalSize += Int64(vals.fileSize ?? 0)
                totalFiles += 1
            }
        }
        
        return (totalSize, totalFiles)
    }
}

