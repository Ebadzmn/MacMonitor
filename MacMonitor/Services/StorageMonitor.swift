//
//  StorageMonitor.swift
//  MacMonitor
//

import Foundation

/// Monitoring service for system storage stats using FileManager resource values.
public final class StorageMonitor: Sendable {
    public init() {}
    
    public func getStorageStats() -> StorageStats {
        let homeURL = FileManager.default.homeDirectoryForCurrentUser
        
        do {
            let resourceValues = try homeURL.resourceValues(forKeys: [
                .volumeTotalCapacityKey,
                .volumeAvailableCapacityForImportantUsageKey,
                .volumeAvailableCapacityKey
            ])
            
            guard let totalCapacity = resourceValues.volumeTotalCapacity else {
                return StorageStats()
            }
            
            let totalBytes = Int64(totalCapacity)
            
            let availableForImportant = resourceValues.volumeAvailableCapacityForImportantUsage
            let availableFallback = resourceValues.volumeAvailableCapacity.map { Int64($0) }
            let freeBytes = availableForImportant ?? availableFallback ?? 0
            
            let usedBytes = max(0, totalBytes - freeBytes)
            let percentage = totalBytes > 0 ? (Double(usedBytes) / Double(totalBytes)) * 100.0 : 0.0
            let clampedPercentage = min(max(percentage, 0.0), 100.0)
            
            return StorageStats(
                usedBytes: usedBytes,
                totalBytes: totalBytes,
                freeBytes: freeBytes,
                usagePercentage: clampedPercentage
            )
        } catch {
            return StorageStats()
        }
    }
}
