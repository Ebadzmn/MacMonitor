//
//  MacMonitorApp.swift
//  MacMonitor
//

import SwiftUI

@main
struct MacMonitorApp: App {
    @StateObject private var viewModel = MonitorViewModel()
    
    init() {
        // App initialization
    }
    
    var body: some Scene {
        MenuBarExtra {
            MenuBarView(viewModel: viewModel)
        } label: {
            HStack(spacing: 3) {
                if viewModel.showIconInMenuBar {
                    Image(systemName: "cpu")
                        .font(.system(size: 9, weight: .bold))
                }
                if !menuBarTitle.isEmpty {
                    Text(menuBarTitle)
                        .font(.system(size: 8, weight: .semibold, design: .monospaced))
                }
            }
        }
        .menuBarExtraStyle(.window)
    }
    
    private var isCompact: Bool {
        return viewModel.useCompactMenuBar || (viewModel.autoCompactOnRecording && viewModel.isScreenRecordingActive)
    }
    
    private var menuBarTitle: String {
        var components: [String] = []
        
        if isCompact {
            if viewModel.showCPUInMenuBar {
                components.append(String(format: "C:%.0f%%", viewModel.stats.cpu.usagePercentage))
            }
            if viewModel.showRAMInMenuBar {
                components.append(String(format: "R:%.0f%%", viewModel.stats.memory.usagePercentage))
            }
            if viewModel.showStorageInMenuBar {
                components.append(String(format: "S:%.0f%%", viewModel.stats.storage.usagePercentage))
            }
            if viewModel.showNetworkInMenuBar {
                let dl = formatCompactSpeed(viewModel.stats.network.downloadBytesPerSecond)
                let ul = formatCompactSpeed(viewModel.stats.network.uploadBytesPerSecond)
                components.append("↓\(dl) ↑\(ul)")
            }
        } else {
            if viewModel.showCPUInMenuBar {
                components.append(String(format: "CPU %.0f%%", viewModel.stats.cpu.usagePercentage))
            }
            if viewModel.showRAMInMenuBar {
                components.append(String(format: "RAM %.0f%%", viewModel.stats.memory.usagePercentage))
            }
            if viewModel.showStorageInMenuBar {
                components.append(String(format: "SSD %.0f%%", viewModel.stats.storage.usagePercentage))
            }
            if viewModel.showNetworkInMenuBar {
                let dl = viewModel.stats.network.formattedDownload
                let ul = viewModel.stats.network.formattedUpload
                components.append("↓\(dl) ↑\(ul)")
            }
        }
        
        if components.isEmpty {
            return viewModel.showIconInMenuBar ? "" : "MacMonitor"
        }
        
        return components.joined(separator: isCompact ? " " : " · ")
    }
    
    private func formatCompactSpeed(_ bytesPerSecond: Double) -> String {
        if bytesPerSecond < 1024 {
            return "0K"
        } else if bytesPerSecond < 1024 * 1024 {
            return String(format: "%.0fK", bytesPerSecond / 1024.0)
        } else {
            return String(format: "%.1fM", bytesPerSecond / (1024.0 * 1024.0))
        }
    }
}
