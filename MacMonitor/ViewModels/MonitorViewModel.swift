//
//  MonitorViewModel.swift
//  MacMonitor
//

import Foundation
import Combine
import SwiftUI
import ServiceManagement
import CoreGraphics

public enum MenuBarDisplayStyle: String, CaseIterable, Identifiable {
    case cpuAndRam = "CPU & RAM"
    case cpuOnly = "CPU Only"
    case ramOnly = "RAM Only"
    case compactIcon = "Icon + CPU"
    
    public var id: String { rawValue }
}

/// Centralized view model managing system statistics monitoring.
/// Uses a single background timer to poll system metrics efficiently.
@MainActor
public final class MonitorViewModel: ObservableObject {
    @Published public private(set) var stats: SystemStats = SystemStats()
    @Published public private(set) var cpuHistory: [Double] = Array(repeating: 0.0, count: 60)
    @Published public private(set) var gpuHistory: [Double] = Array(repeating: 0.0, count: 60)
    @Published public private(set) var memoryHistory: [Double] = Array(repeating: 0.0, count: 60)
    @Published public private(set) var downloadHistory: [Double] = Array(repeating: 0.0, count: 60)
    @Published public private(set) var uploadHistory: [Double] = Array(repeating: 0.0, count: 60)
    @Published public private(set) var runningProcesses: [AppProcessInfo] = []
    
    // User Settings
    @AppStorage("updateIntervalSeconds") public var updateIntervalSeconds: Double = 1.0 {
        didSet {
            restartTimer()
        }
    }
    @AppStorage("showCPUInMenuBar") public var showCPUInMenuBar: Bool = true
    @AppStorage("showGPUInMenuBar") public var showGPUInMenuBar: Bool = false
    @AppStorage("showRAMInMenuBar") public var showRAMInMenuBar: Bool = true
    @AppStorage("showStorageInMenuBar") public var showStorageInMenuBar: Bool = false
    @AppStorage("showNetworkInMenuBar") public var showNetworkInMenuBar: Bool = true
    @AppStorage("showIconInMenuBar") public var showIconInMenuBar: Bool = true
    @AppStorage("useCompactMenuBar") public var useCompactMenuBar: Bool = false
    @AppStorage("autoCompactOnRecording") public var autoCompactOnRecording: Bool = true
    @Published public private(set) var isScreenRecordingActive: Bool = false
    @Published public var launchAtLogin: Bool = false {
        didSet {
            updateLaunchAtLogin()
        }
    }
    
    private let cpuMonitor = CPUMonitor()
    private let gpuMonitor = GPUMonitor()
    private let memoryMonitor = MemoryMonitor()
    private let storageMonitor = StorageMonitor()
    private let networkMonitor = NetworkMonitor()
    private let batteryMonitor = BatteryMonitor()
    private let processMonitor = ProcessMonitor()
    public let clipboardMonitor = ClipboardMonitor()
    public let cacheCleaner = CacheCleanerService()
    
    private var timer: Timer?
    private let maxHistoryCount = 60
    
    public init() {
        if #available(macOS 13.0, *) {
            self.launchAtLogin = SMAppService.mainApp.status == .enabled
        }
        startMonitoring()
    }
    
    private func updateLaunchAtLogin() {
        if #available(macOS 13.0, *) {
            do {
                if launchAtLogin {
                    if SMAppService.mainApp.status != .enabled {
                        try SMAppService.mainApp.register()
                    }
                } else {
                    if SMAppService.mainApp.status == .enabled {
                        try SMAppService.mainApp.unregister()
                    }
                }
            } catch {
                print("Failed to update Launch at Login status: \(error)")
            }
        }
    }
    
    deinit {
        timer?.invalidate()
    }
    
    public func startMonitoring() {
        guard timer == nil else { return }
        
        updateStats()
        
        timer = Timer.scheduledTimer(withTimeInterval: updateIntervalSeconds, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            Task { @MainActor in
                self.updateStats()
            }
        }
        timer?.tolerance = 0.1
    }
    
    public func stopMonitoring() {
        timer?.invalidate()
        timer = nil
    }
    
    public func restartTimer() {
        stopMonitoring()
        startMonitoring()
    }
    
    public func refreshNow() {
        updateStats()
    }
    
    private func updateStats() {
        let cpuMon = self.cpuMonitor
        let gpuMon = self.gpuMonitor
        let memMon = self.memoryMonitor
        let storMon = self.storageMonitor
        let netMon = self.networkMonitor
        let batMon = self.batteryMonitor
        let procMon = self.processMonitor
        
        Task.detached(priority: .utility) {
            let apps = await NSWorkspace.shared.runningApplications
            let isRecording = apps.contains(where: { app in
                if let bundleID = app.bundleIdentifier, (bundleID.contains("screencapture") || bundleID.contains("ScreenRecording")) {
                    return true
                }
                let name = app.localizedName ?? app.executableURL?.lastPathComponent ?? ""
                return name.lowercased().contains("screencapture")
            })
            let cpu = cpuMon.getCPUStats()
            let gpu = gpuMon.getGPUStats()
            let memory = memMon.getMemoryStats()
            let storage = storMon.getStorageStats()
            let network = netMon.getNetworkStats()
            let battery = batMon.getBatteryStats()
            let processes = procMon.getRunningApps()
            let uptime = ProcessInfo.processInfo.systemUptime
            let now = Date()
            
            let newStats = SystemStats(
                cpu: cpu,
                gpu: gpu,
                memory: memory,
                storage: storage,
                network: network,
                battery: battery,
                systemUptime: uptime,
                timestamp: now
            )
            
            await MainActor.run { [weak self] in
                guard let self = self else { return }
                self.stats = newStats
                self.isScreenRecordingActive = isRecording
                self.runningProcesses = processes
                self.cpuHistory.append(cpu.usagePercentage)
                if self.cpuHistory.count > self.maxHistoryCount {
                    self.cpuHistory.removeFirst(self.cpuHistory.count - self.maxHistoryCount)
                }
                self.gpuHistory.append(gpu.usagePercentage)
                if self.gpuHistory.count > self.maxHistoryCount {
                    self.gpuHistory.removeFirst(self.gpuHistory.count - self.maxHistoryCount)
                }
                self.memoryHistory.append(memory.usagePercentage)
                if self.memoryHistory.count > self.maxHistoryCount {
                    self.memoryHistory.removeFirst(self.memoryHistory.count - self.maxHistoryCount)
                }
                // Track network speed history (in KB/s for graph scaling)
                self.downloadHistory.append(network.downloadBytesPerSecond / 1024.0)
                if self.downloadHistory.count > self.maxHistoryCount {
                    self.downloadHistory.removeFirst(self.downloadHistory.count - self.maxHistoryCount)
                }
                self.uploadHistory.append(network.uploadBytesPerSecond / 1024.0)
                if self.uploadHistory.count > self.maxHistoryCount {
                    self.uploadHistory.removeFirst(self.uploadHistory.count - self.maxHistoryCount)
                }
            }
        }
    }
    
    public func terminateApp(pid: pid_t, force: Bool = false) {
        let success = processMonitor.terminateProcess(pid: pid, force: force)
        if success {
            refreshNow()
        }
    }
}
