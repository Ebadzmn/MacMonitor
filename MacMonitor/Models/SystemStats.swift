//
//  SystemStats.swift
//  MacMonitor
//

import Foundation

public struct CPUStats: Sendable {
    public let usagePercentage: Double
    public let coreCount: Int
    public let perCoreUsage: [Double]
    
    public init(
        usagePercentage: Double = 0.0,
        coreCount: Int = ProcessInfo.processInfo.processorCount,
        perCoreUsage: [Double] = []
    ) {
        self.usagePercentage = usagePercentage
        self.coreCount = coreCount
        self.perCoreUsage = perCoreUsage.isEmpty ? Array(repeating: usagePercentage, count: coreCount) : perCoreUsage
    }
}

public struct MemoryStats: Sendable {
    public let usedBytes: UInt64
    public let totalBytes: UInt64
    public let freeBytes: UInt64
    public let usagePercentage: Double
    public let activeBytes: UInt64
    public let wireBytes: UInt64
    public let compressedBytes: UInt64
    public let swapBytes: UInt64
    
    public init(
        usedBytes: UInt64 = 0,
        totalBytes: UInt64 = 0,
        freeBytes: UInt64 = 0,
        usagePercentage: Double = 0.0,
        activeBytes: UInt64 = 0,
        wireBytes: UInt64 = 0,
        compressedBytes: UInt64 = 0,
        swapBytes: UInt64 = 0
    ) {
        self.usedBytes = usedBytes
        self.totalBytes = totalBytes
        self.freeBytes = freeBytes
        self.usagePercentage = usagePercentage
        self.activeBytes = activeBytes
        self.wireBytes = wireBytes
        self.compressedBytes = compressedBytes
        self.swapBytes = swapBytes
    }
    
    public var formattedUsed: String {
        ByteCountFormatter.string(fromByteCount: Int64(usedBytes), countStyle: .memory)
    }
    
    public var formattedTotal: String {
        ByteCountFormatter.string(fromByteCount: Int64(totalBytes), countStyle: .memory)
    }
    
    public var formattedFree: String {
        ByteCountFormatter.string(fromByteCount: Int64(freeBytes), countStyle: .memory)
    }
    
    public var formattedActive: String {
        ByteCountFormatter.string(fromByteCount: Int64(activeBytes), countStyle: .memory)
    }
    
    public var formattedWired: String {
        ByteCountFormatter.string(fromByteCount: Int64(wireBytes), countStyle: .memory)
    }
    
    public var formattedCompressed: String {
        ByteCountFormatter.string(fromByteCount: Int64(compressedBytes), countStyle: .memory)
    }
    
    public var formattedSwap: String {
        ByteCountFormatter.string(fromByteCount: Int64(swapBytes), countStyle: .memory)
    }
}

public struct StorageStats: Sendable {
    public let usedBytes: Int64
    public let totalBytes: Int64
    public let freeBytes: Int64
    public let usagePercentage: Double
    
    public init(usedBytes: Int64 = 0, totalBytes: Int64 = 0, freeBytes: Int64 = 0, usagePercentage: Double = 0.0) {
        self.usedBytes = usedBytes
        self.totalBytes = totalBytes
        self.freeBytes = freeBytes
        self.usagePercentage = usagePercentage
    }
    
    public var formattedUsed: String {
        ByteCountFormatter.string(fromByteCount: usedBytes, countStyle: .file)
    }
    
    public var formattedTotal: String {
        ByteCountFormatter.string(fromByteCount: totalBytes, countStyle: .file)
    }
    
    public var formattedFree: String {
        ByteCountFormatter.string(fromByteCount: freeBytes, countStyle: .file)
    }
}

public struct NetworkStats: Sendable {
    public let uploadBytesPerSecond: Double
    public let downloadBytesPerSecond: Double
    
    public init(uploadBytesPerSecond: Double = 0.0, downloadBytesPerSecond: Double = 0.0) {
        self.uploadBytesPerSecond = uploadBytesPerSecond
        self.downloadBytesPerSecond = downloadBytesPerSecond
    }
    
    public var formattedUpload: String {
        formatSpeed(uploadBytesPerSecond)
    }
    
    public var formattedDownload: String {
        formatSpeed(downloadBytesPerSecond)
    }
    
    private func formatSpeed(_ bytesPerSec: Double) -> String {
        if bytesPerSec >= 1_000_000_000 {
            return String(format: "%.1f GB/s", bytesPerSec / 1_000_000_000)
        } else if bytesPerSec >= 1_000_000 {
            return String(format: "%.1f MB/s", bytesPerSec / 1_000_000)
        } else if bytesPerSec >= 1_000 {
            return String(format: "%.0f KB/s", bytesPerSec / 1_000)
        } else {
            return String(format: "%.0f B/s", bytesPerSec)
        }
    }
}

public struct BatteryStats: Sendable {
    public let isPresent: Bool
    public let percentage: Double
    public let isCharging: Bool
    public let cycleCount: Int?
    public let healthPercentage: Double?
    public let condition: String?
    
    public init(
        isPresent: Bool = false,
        percentage: Double = 0.0,
        isCharging: Bool = false,
        cycleCount: Int? = nil,
        healthPercentage: Double? = nil,
        condition: String? = nil
    ) {
        self.isPresent = isPresent
        self.percentage = percentage
        self.isCharging = isCharging
        self.cycleCount = cycleCount
        self.healthPercentage = healthPercentage
        self.condition = condition
    }
}

public struct GPUStats: Sendable {
    public let name: String
    public let usagePercentage: Double
    public let memoryUsedBytes: UInt64
    public let memoryTotalBytes: UInt64
    public let rendererPercentage: Double
    public let tilerPercentage: Double
    
    public init(
        name: String = "Apple GPU",
        usagePercentage: Double = 0.0,
        memoryUsedBytes: UInt64 = 0,
        memoryTotalBytes: UInt64 = 0,
        rendererPercentage: Double = 0.0,
        tilerPercentage: Double = 0.0
    ) {
        self.name = name
        self.usagePercentage = usagePercentage
        self.memoryUsedBytes = memoryUsedBytes
        self.memoryTotalBytes = memoryTotalBytes
        self.rendererPercentage = rendererPercentage
        self.tilerPercentage = tilerPercentage
    }
    
    public var formattedMemoryUsed: String {
        ByteCountFormatter.string(fromByteCount: Int64(memoryUsedBytes), countStyle: .memory)
    }
    
    public var formattedMemoryTotal: String {
        ByteCountFormatter.string(fromByteCount: Int64(memoryTotalBytes), countStyle: .memory)
    }
}

public struct SystemStats: Sendable {
    public let cpu: CPUStats
    public let gpu: GPUStats
    public let memory: MemoryStats
    public let storage: StorageStats
    public let network: NetworkStats
    public let battery: BatteryStats
    public let systemUptime: TimeInterval
    public let timestamp: Date
    
    public init(
        cpu: CPUStats = CPUStats(),
        gpu: GPUStats = GPUStats(),
        memory: MemoryStats = MemoryStats(),
        storage: StorageStats = StorageStats(),
        network: NetworkStats = NetworkStats(),
        battery: BatteryStats = BatteryStats(),
        systemUptime: TimeInterval = ProcessInfo.processInfo.systemUptime,
        timestamp: Date = Date()
    ) {
        self.cpu = cpu
        self.gpu = gpu
        self.memory = memory
        self.storage = storage
        self.network = network
        self.battery = battery
        self.systemUptime = systemUptime
        self.timestamp = timestamp
    }
    
    public var formattedUptime: String {
        let totalSeconds = Int(systemUptime)
        let days = totalSeconds / 86400
        let hours = (totalSeconds % 86400) / 3600
        let minutes = (totalSeconds % 3600) / 60
        
        if days > 0 {
            return "\(days)d \(hours)h \(minutes)m"
        } else if hours > 0 {
            return "\(hours)h \(minutes)m"
        } else {
            return "\(minutes)m"
        }
    }
}
