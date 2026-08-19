//
//  NetworkMonitor.swift
//  MacMonitor
//

import Foundation
import Darwin

/// Monitoring service for Network activity (Bytes In / Bytes Out).
public final class NetworkMonitor: Sendable {
    private class State {
        var prevUploadBytes: UInt64 = 0
        var prevDownloadBytes: UInt64 = 0
        var prevTimestamp: Date?
    }
    
    private let state = State()
    private let lock = NSLock()
    
    public init() {}
    
    public func getNetworkStats() -> NetworkStats {
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let firstAddr = ifaddr else {
            return NetworkStats()
        }
        defer { freeifaddrs(ifaddr) }
        
        var totalIBytes: UInt64 = 0
        var totalOBytes: UInt64 = 0
        
        var ptr: UnsafeMutablePointer<ifaddrs>? = firstAddr
        while ptr != nil {
            guard let interface = ptr?.pointee else { break }
            let flags = Int32(interface.ifa_flags)
            
            // Loopback check (IFF_LOOPBACK)
            if (flags & IFF_UP) != 0 && (flags & IFF_LOOPBACK) == 0 {
                let addr = interface.ifa_addr.pointee
                if addr.sa_family == UInt8(AF_LINK) {
                    if let data = interface.ifa_data {
                        let networkData = data.assumingMemoryBound(to: if_data.self).pointee
                        totalIBytes += UInt64(networkData.ifi_ibytes)
                        totalOBytes += UInt64(networkData.ifi_obytes)
                    }
                }
            }
            ptr = interface.ifa_next
        }
        
        lock.lock()
        defer { lock.unlock() }
        
        let now = Date()
        var uploadSpeed: Double = 0.0
        var downloadSpeed: Double = 0.0
        
        if let prevTime = state.prevTimestamp {
            let timeInterval = now.timeIntervalSince(prevTime)
            if timeInterval > 0 {
                let uploadDiff = totalOBytes >= state.prevUploadBytes ? totalOBytes - state.prevUploadBytes : 0
                let downloadDiff = totalIBytes >= state.prevDownloadBytes ? totalIBytes - state.prevDownloadBytes : 0
                
                uploadSpeed = Double(uploadDiff) / timeInterval
                downloadSpeed = Double(downloadDiff) / timeInterval
            }
        }
        
        state.prevUploadBytes = totalOBytes
        state.prevDownloadBytes = totalIBytes
        state.prevTimestamp = now
        
        return NetworkStats(uploadBytesPerSecond: uploadSpeed, downloadBytesPerSecond: downloadSpeed)
    }
}
