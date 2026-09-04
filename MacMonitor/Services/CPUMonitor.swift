//
//  CPUMonitor.swift
//  MacMonitor
//

import Foundation
import Darwin

/// Monitoring service for CPU stats using Darwin host statistics API (`host_processor_info`).
/// Works across Intel and Apple Silicon Macs.
public final class CPUMonitor: Sendable {
    // Protected state for thread safety
    private class State {
        var prevCpuInfo: processor_info_array_t?
        var prevNumCpuInfo: mach_msg_type_number_t = 0
        
        deinit {
            if let prevCpuInfo = prevCpuInfo {
                let prevSize = MemoryLayout<integer_t>.size * Int(prevNumCpuInfo)
                let address = vm_address_t(bitPattern: prevCpuInfo)
                vm_deallocate(mach_task_self_, address, vm_size_t(prevSize))
            }
        }
    }
    
    private let state = State()
    private let lock = NSLock()
    
    public init() {}
    
    public func getCPUStats() -> CPUStats {
        var numCPUs: natural_t = 0
        var cpuInfo: processor_info_array_t?
        var numCPUInfo: mach_msg_type_number_t = 0
        
        let hostPort = mach_host_self()
        let result = host_processor_info(
            hostPort,
            PROCESSOR_CPU_LOAD_INFO,
            &numCPUs,
            &cpuInfo,
            &numCPUInfo
        )
        
        mach_port_deallocate(mach_task_self_, hostPort)
        
        guard result == KERN_SUCCESS, let cpuInfo = cpuInfo else {
            return CPUStats(usagePercentage: 0.0, coreCount: ProcessInfo.processInfo.processorCount)
        }
        
        lock.lock()
        defer { lock.unlock() }
        
        var totalUsagePercentage: Double = 0.0
        let coreCount = Int(numCPUs)
        var perCoreUsage: [Double] = Array(repeating: 0.0, count: coreCount)
        
        if let prevCpuInfo = state.prevCpuInfo {
            var totalUser: UInt32 = 0
            var totalSystem: UInt32 = 0
            var totalIdle: UInt32 = 0
            var totalNice: UInt32 = 0
            
            for i in 0..<coreCount {
                let baseOffset = Int32(i) * CPU_STATE_MAX
                
                let userDelta = cpuInfo[Int(baseOffset + CPU_STATE_USER)] - prevCpuInfo[Int(baseOffset + CPU_STATE_USER)]
                let systemDelta = cpuInfo[Int(baseOffset + CPU_STATE_SYSTEM)] - prevCpuInfo[Int(baseOffset + CPU_STATE_SYSTEM)]
                let idleDelta = cpuInfo[Int(baseOffset + CPU_STATE_IDLE)] - prevCpuInfo[Int(baseOffset + CPU_STATE_IDLE)]
                let niceDelta = cpuInfo[Int(baseOffset + CPU_STATE_NICE)] - prevCpuInfo[Int(baseOffset + CPU_STATE_NICE)]
                
                let coreUser = UInt32(max(0, userDelta))
                let coreSystem = UInt32(max(0, systemDelta))
                let coreIdle = UInt32(max(0, idleDelta))
                let coreNice = UInt32(max(0, niceDelta))
                
                let coreTicks = Double(coreUser + coreSystem + coreIdle + coreNice)
                if coreTicks > 0 {
                    let coreUsed = Double(coreUser + coreSystem + coreNice)
                    perCoreUsage[i] = min(max((coreUsed / coreTicks) * 100.0, 0.0), 100.0)
                }
                
                totalUser += coreUser
                totalSystem += coreSystem
                totalIdle += coreIdle
                totalNice += coreNice
            }
            
            let totalTicks = Double(totalUser + totalSystem + totalIdle + totalNice)
            if totalTicks > 0 {
                let usedTicks = Double(totalUser + totalSystem + totalNice)
                totalUsagePercentage = (usedTicks / totalTicks) * 100.0
            }
            
            // Deallocate previous memory buffer
            let prevSize = MemoryLayout<integer_t>.size * Int(state.prevNumCpuInfo)
            let address = vm_address_t(bitPattern: prevCpuInfo)
            vm_deallocate(mach_task_self_, address, vm_size_t(prevSize))
        }
        
        // Save current CPU info for next tick comparison
        state.prevCpuInfo = cpuInfo
        state.prevNumCpuInfo = numCPUInfo
        
        // Clamp result between 0% and 100%
        let clampedUsage = min(max(totalUsagePercentage, 0.0), 100.0)
        return CPUStats(usagePercentage: clampedUsage, coreCount: coreCount, perCoreUsage: perCoreUsage)
    }
}
