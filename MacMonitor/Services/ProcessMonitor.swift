//
//  ProcessMonitor.swift
//  MacMonitor
//

import Foundation
import AppKit
import Darwin

public struct AppProcessInfo: Identifiable, Sendable {
    public var id: pid_t { pid }
    public let pid: pid_t
    public let name: String
    public let bundleIdentifier: String?
    public let memoryBytes: UInt64
    public let cpuPercentage: Double
    public let icon: NSImage?
    public let isTerminable: Bool
    
    public var formattedMemory: String {
        ByteCountFormatter.string(fromByteCount: Int64(memoryBytes), countStyle: .memory)
    }
}

public final class ProcessMonitor: @unchecked Sendable {
    public init() {}
    
    public static var isAccessibilityGranted: Bool {
        return AXIsProcessTrusted()
    }
    
    public static func requestAccessibilityPermission() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        let trusted = AXIsProcessTrustedWithOptions(options)
        
        if !trusted {
            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                NSWorkspace.shared.open(url)
            }
        }
    }
    
    public func getRunningApps() -> [AppProcessInfo] {
        let workspace = NSWorkspace.shared
        let runningApps = workspace.runningApplications
        
        var processes: [AppProcessInfo] = []
        
        for app in runningApps {
            // Only list regular user-facing GUI apps (e.g. Safari, Xcode, Finder, Chrome, etc.)
            // Accessory apps (like WindowServer, Spotlight, linkd) require root privileges to kill.
            guard app.activationPolicy == .regular else { continue }
            guard let appName = app.localizedName, !appName.isEmpty else { continue }
            
            let pid = app.processIdentifier
            let memory = getMemoryForPID(pid)
            let cpu = getCPUForPID(pid)
            let icon = app.icon
            let bundleId = app.bundleIdentifier
            
            // Check if app can be terminated (don't terminate self)
            let canTerminate = app.processIdentifier != ProcessInfo.processInfo.processIdentifier
            
            let info = AppProcessInfo(
                pid: pid,
                name: appName,
                bundleIdentifier: bundleId,
                memoryBytes: memory,
                cpuPercentage: cpu,
                icon: icon,
                isTerminable: canTerminate
            )
            
            processes.append(info)
        }
        
        // Sort processes by memory usage descending by default
        return processes.sorted { $0.memoryBytes > $1.memoryBytes }
    }
    
    public func terminateProcess(pid: pid_t, force: Bool = false) -> Bool {
        // 1. Try NSRunningApplication force terminate / terminate
        if let app = NSRunningApplication(processIdentifier: pid) {
            if force {
                _ = app.forceTerminate()
            } else {
                _ = app.terminate()
            }
        }
        
        // 2. Direct system POSIX signal
        _ = kill(pid, force ? SIGKILL : SIGTERM)
        
        // 3. System task execution fallback (`kill -9 <pid>`)
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/kill")
        task.arguments = ["-9", "\(pid)"]
        
        do {
            try task.run()
            task.waitUntilExit()
            return task.terminationStatus == 0
        } catch {
            print("Failed to run kill task: \(error)")
        }
        
        return true
    }
    
    // MARK: - Private Helpers
    
    private func getMemoryForPID(_ pid: pid_t) -> UInt64 {
        var procInfo = proc_taskinfo()
        let size = MemoryLayout<proc_taskinfo>.size
        let result = proc_pidinfo(pid, PROC_PIDTASKINFO, 0, &procInfo, Int32(size))
        
        if result == size {
            return UInt64(procInfo.pti_resident_size)
        }
        return 0
    }
    
    private func getCPUForPID(_ pid: pid_t) -> Double {
        var procInfo = proc_taskinfo()
        let size = MemoryLayout<proc_taskinfo>.size
        let result = proc_pidinfo(pid, PROC_PIDTASKINFO, 0, &procInfo, Int32(size))
        
        if result == size {
            // pti_total_user + pti_total_system in nanoseconds
            let totalTime = Double(procInfo.pti_total_user + procInfo.pti_total_system) / 1_000_000_000.0
            // Rough estimation for display
            return min(totalTime, 100.0)
        }
        return 0.0
    }
}
