//
//  BatteryMonitor.swift
//  MacMonitor
//

import Foundation
import IOKit.ps
import IOKit

/// Monitoring service for Battery level, charging status, health, and cycle count using IOKit.
public final class BatteryMonitor: Sendable {
    public init() {}
    
    public func getBatteryStats() -> BatteryStats {
        guard let snapshot = IOPSCopyPowerSourcesInfo()?.takeRetainedValue() else {
            return BatteryStats(isPresent: false, percentage: 0, isCharging: false)
        }
        
        guard let sources = IOPSCopyPowerSourcesList(snapshot)?.takeRetainedValue() as? [CFTypeRef] else {
            return BatteryStats(isPresent: false, percentage: 0, isCharging: false)
        }
        
        var isPresent = false
        var percentage: Double = 0
        var isCharging = false
        
        for source in sources {
            guard let description = IOPSGetPowerSourceDescription(snapshot, source)?.takeUnretainedValue() as? [String: Any] else {
                continue
            }
            
            let present = (description[kIOPSIsPresentKey] as? Bool) ?? false
            guard present else { continue }
            
            isPresent = true
            let currentCapacity = (description[kIOPSCurrentCapacityKey] as? Int) ?? 0
            let maxCapacity = (description[kIOPSMaxCapacityKey] as? Int) ?? 100
            isCharging = (description[kIOPSIsChargingKey] as? Bool) ?? false
            
            percentage = maxCapacity > 0 ? (Double(currentCapacity) / Double(maxCapacity)) * 100.0 : 0.0
            break
        }
        
        guard isPresent else {
            return BatteryStats(isPresent: false, percentage: 0, isCharging: false)
        }
        
        // Fetch detailed battery metrics (Health % & Cycle Count) via IOKit SmartBattery service
        let (cycleCount, healthPercentage, condition) = fetchSmartBatteryDetails()
        
        return BatteryStats(
            isPresent: true,
            percentage: min(max(percentage, 0.0), 100.0),
            isCharging: isCharging,
            cycleCount: cycleCount,
            healthPercentage: healthPercentage,
            condition: condition
        )
    }
    
    private func fetchSmartBatteryDetails() -> (cycleCount: Int?, healthPercentage: Double?, condition: String?) {
        let entry = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery"))
        guard entry != 0 else {
            return (nil, nil, nil)
        }
        defer { IOObjectRelease(entry) }
        
        var properties: Unmanaged<CFMutableDictionary>?
        guard IORegistryEntryCreateCFProperties(entry, &properties, kCFAllocatorDefault, 0) == KERN_SUCCESS,
              let propDict = properties?.takeRetainedValue() as? [String: Any] else {
            return (nil, nil, nil)
        }
        
        let cycleCount = propDict["CycleCount"] as? Int
        
        var healthPercentage: Double? = nil
        let maxCap = propDict["AppleRawMaxCapacity"] as? Double ?? (propDict["MaxCapacity"] as? Double)
        let designCap = propDict["DesignCapacity"] as? Double
        
        if let maxCap = maxCap, let designCap = designCap, designCap > 0 {
            healthPercentage = min(max((maxCap / designCap) * 100.0, 0.0), 100.0)
        }
        
        let condition = propDict["PermanentFailureStatus"] as? Int == 0 ? "Normal" : "Service Recommended"
        
        return (cycleCount, healthPercentage, condition)
    }
}
