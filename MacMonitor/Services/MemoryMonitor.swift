//
//  MemoryMonitor.swift
//  MacMonitor
//

import Foundation
import Darwin

/// Monitoring service for Memory (RAM) stats using macOS `host_statistics64` and `vm_statistics64`.
public final class MemoryMonitor: Sendable {
    public init() {}
    
    public func getMemoryStats() -> MemoryStats {
        let totalMemory = ProcessInfo.processInfo.physicalMemory
        guard totalMemory > 0 else {
            return MemoryStats()
        }
        
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64_data_t>.size / MemoryLayout<integer_t>.size)
        var vmStats = vm_statistics64_data_t()
        
        let hostPort = mach_host_self()
        let result = withUnsafeMutablePointer(to: &vmStats) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { integerPointer in
                host_statistics64(hostPort, HOST_VM_INFO64, integerPointer, &count)
            }
        }
        mach_port_deallocate(mach_task_self_, hostPort)
        
        guard result == KERN_SUCCESS else {
            return MemoryStats(usedBytes: 0, totalBytes: totalMemory, freeBytes: totalMemory, usagePercentage: 0.0)
        }
        
        let pageSize = UInt64(vm_kernel_page_size)
        
        // Memory categorizations from vm_statistics64
        let activeBytes = UInt64(vmStats.active_count) * pageSize
        let wireBytes = UInt64(vmStats.wire_count) * pageSize
        let compressedBytes = UInt64(vmStats.compressor_page_count) * pageSize
        let inactiveBytes = UInt64(vmStats.inactive_count) * pageSize
        let freeBytesFromVM = UInt64(vmStats.free_count) * pageSize
        
        // Active + Wired + Compressed is standard macOS "Used Memory" representation
        let usedBytes = activeBytes + wireBytes + compressedBytes
        let freeAndInactiveBytes = freeBytesFromVM + inactiveBytes
        
        let availableFree = min(freeAndInactiveBytes, totalMemory > usedBytes ? (totalMemory - usedBytes) : 0)
        let actualUsed = min(usedBytes, totalMemory)
        
        // Swap memory check via sysctl vm.swapusage
        var swapBytes: UInt64 = 0
        var swapUsage = xsw_usage()
        var swapSize = MemoryLayout<xsw_usage>.size
        if sysctlbyname("vm.swapusage", &swapUsage, &swapSize, nil, 0) == 0 {
            swapBytes = UInt64(swapUsage.xsu_used)
        }
        
        let percentage = (Double(actualUsed) / Double(totalMemory)) * 100.0
        let clampedPercentage = min(max(percentage, 0.0), 100.0)
        
        return MemoryStats(
            usedBytes: actualUsed,
            totalBytes: totalMemory,
            freeBytes: availableFree,
            usagePercentage: clampedPercentage,
            activeBytes: activeBytes,
            wireBytes: wireBytes,
            compressedBytes: compressedBytes,
            swapBytes: swapBytes
        )
    }
}
