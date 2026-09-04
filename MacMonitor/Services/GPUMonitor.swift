//
//  GPUMonitor.swift
//  MacMonitor
//

import Foundation
import IOKit
import Metal

/// Monitoring service for GPU stats using IOKit IOAccelerator and Metal APIs.
/// Provides real-time GPU load %, VRAM usage, and GPU chip identification.
public final class GPUMonitor: Sendable {
    private let cachedGPUName: String
    private let cachedMaxMemory: UInt64
    
    public init() {
        if let metalDevice = MTLCopyAllDevices().first {
            self.cachedGPUName = metalDevice.name
            self.cachedMaxMemory = UInt64(metalDevice.recommendedMaxWorkingSetSize)
        } else {
            self.cachedGPUName = "Apple Silicon GPU"
            self.cachedMaxMemory = ProcessInfo.processInfo.physicalMemory / 2
        }
    }
    
    public func getGPUStats() -> GPUStats {
        var iterator: io_iterator_t = 0
        let matching = IOServiceMatching("IOAccelerator")
        let result = IOServiceGetMatchingServices(kIOMainPortDefault, matching, &iterator)
        
        guard result == kIOReturnSuccess else {
            return GPUStats(name: cachedGPUName, memoryTotalBytes: cachedMaxMemory)
        }
        
        var totalDeviceUtil: Double = 0.0
        var totalRendererUtil: Double = 0.0
        var totalTilerUtil: Double = 0.0
        var totalMemoryInUse: UInt64 = 0
        var acceleratorCount = 0
        
        var service = IOIteratorNext(iterator)
        while service != 0 {
            if let props = IORegistryEntryCreateCFProperty(service, "PerformanceStatistics" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? [String: Any] {
                
                if let devUtil = props["Device Utilization %"] as? NSNumber {
                    totalDeviceUtil += devUtil.doubleValue
                } else if let gpuCoreUtil = props["GPU Core Utilization %"] as? NSNumber {
                    totalDeviceUtil += gpuCoreUtil.doubleValue
                }
                
                if let rendererUtil = props["Renderer Utilization %"] as? NSNumber {
                    totalRendererUtil += rendererUtil.doubleValue
                }
                
                if let tilerUtil = props["Tiler Utilization %"] as? NSNumber {
                    totalTilerUtil += tilerUtil.doubleValue
                }
                
                if let memInUse = props["In use system memory"] as? NSNumber {
                    totalMemoryInUse += memInUse.uint64Value
                }
                
                acceleratorCount += 1
            }
            IOObjectRelease(service)
            service = IOIteratorNext(iterator)
        }
        IOObjectRelease(iterator)
        
        let avgDeviceUtil = acceleratorCount > 0 ? (totalDeviceUtil / Double(acceleratorCount)) : 0.0
        let avgRendererUtil = acceleratorCount > 0 ? (totalRendererUtil / Double(acceleratorCount)) : 0.0
        let avgTilerUtil = acceleratorCount > 0 ? (totalTilerUtil / Double(acceleratorCount)) : 0.0
        
        return GPUStats(
            name: cachedGPUName,
            usagePercentage: min(100.0, max(0.0, avgDeviceUtil)),
            memoryUsedBytes: totalMemoryInUse,
            memoryTotalBytes: cachedMaxMemory,
            rendererPercentage: min(100.0, max(0.0, avgRendererUtil)),
            tilerPercentage: min(100.0, max(0.0, avgTilerUtil))
        )
    }
}
