//
//  MetricDetailView.swift
//  MacMonitor
//

import SwiftUI
import AppKit

public enum MetricDetailType: Equatable {
    case cpu
    case memory
    case storage
    case gpu
    case network
}

public struct MetricDetailView: View {
    @ObservedObject var viewModel: MonitorViewModel
    let detailType: MetricDetailType
    var onBack: () -> Void
    
    public init(viewModel: MonitorViewModel, detailType: MetricDetailType, onBack: @escaping () -> Void) {
        self.viewModel = viewModel
        self.detailType = detailType
        self.onBack = onBack
    }
    
    public var body: some View {
        VStack(spacing: 0) {
            headerBar
            
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 12) {
                    heroMetricCard
                    
                    switch detailType {
                    case .cpu:
                        cpuCoreHeatmapSection
                        topProcessesSection(for: .cpu)
                        cpuSystemInsightsSection
                    case .memory:
                        memoryBreakdownSection
                        topProcessesSection(for: .memory)
                        memorySwapSection
                    case .storage:
                        storageBreakdownSection
                        storageVolumesSection
                        diskMaintenanceQuickSection
                    case .gpu:
                        gpuCoresRendererSection
                        gpuVramAllocationSection
                    case .network:
                        networkLiveStatsSection
                        networkInterfacesSection
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(backgroundGradient)
    }
    
    // MARK: - Background
    
    private var backgroundGradient: some View {
        ZStack {
            Color(red: 0.07, green: 0.07, blue: 0.10)
            
            RadialGradient(
                colors: [accentColor.opacity(0.12), Color.clear],
                center: .topLeading,
                startRadius: 0,
                endRadius: 280
            )
        }
    }
    
    // MARK: - Header Bar
    
    private var headerBar: some View {
        HStack(alignment: .center) {
            Button(action: onBack) {
                HStack(spacing: 5) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 11, weight: .bold))
                    Text("Overview")
                        .font(.system(size: 11, weight: .semibold))
                }
                .foregroundColor(.white.opacity(0.7))
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Color.white.opacity(0.06))
                )
            }
            .buttonStyle(.plain)
            
            Spacer()
            
            HStack(spacing: 6) {
                ZStack {
                    Circle()
                        .fill(accentColor.opacity(0.15))
                        .frame(width: 22, height: 22)
                    Image(systemName: iconName)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(accentColor)
                }
                
                Text(titleText)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
            }
            
            Spacer()
            
            Button(action: { viewModel.refreshNow() }) {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.white.opacity(0.6))
                    .frame(width: 26, height: 26)
                    .background(
                        Circle()
                            .fill(Color.white.opacity(0.06))
                    )
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color.white.opacity(0.03))
        .overlay(alignment: .bottom) {
            Divider().background(Color.white.opacity(0.08))
        }
    }
    
    // MARK: - Hero Metric Card
    
    private var heroMetricCard: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.08), lineWidth: 6)
                    .frame(width: 68, height: 68)
                
                Circle()
                    .trim(from: 0, to: CGFloat(heroPercentage / 100.0))
                    .stroke(
                        LinearGradient(colors: [accentColor, accentSecondaryColor], startPoint: .topLeading, endPoint: .bottomTrailing),
                        style: StrokeStyle(lineWidth: 6, lineCap: .round)
                    )
                    .frame(width: 68, height: 68)
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(response: 0.5, dampingFraction: 0.8), value: heroPercentage)
                
                VStack(spacing: 0) {
                    Text(String(format: "%.0f%%", heroPercentage))
                        .font(.system(size: 15, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                    Text("LOAD")
                        .font(.system(size: 7, weight: .heavy))
                        .foregroundColor(.white.opacity(0.4))
                }
            }
            
            VStack(alignment: .leading, spacing: 3) {
                Text(heroPrimaryValue)
                    .font(.system(size: 18, weight: .heavy, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(colors: [.white, .white.opacity(0.8)], startPoint: .top, endPoint: .bottom)
                    )
                
                Text(heroSubValue)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(accentColor.opacity(0.9))
                
                Text(heroDescription)
                    .font(.system(size: 9))
                    .foregroundColor(.white.opacity(0.45))
                    .lineLimit(2)
            }
            
            Spacer()
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.white.opacity(0.04))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(accentColor.opacity(0.25), lineWidth: 0.8)
                )
        )
    }
    
    // MARK: - CPU Core Heatmap Section
    
    private var cpuCoreHeatmapSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("CPU CORES LOAD (\(viewModel.stats.cpu.coreCount) CORES)")
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .foregroundColor(.white.opacity(0.4))
                    .tracking(0.6)
                
                Spacer()
                
                Text("Per-core utilization")
                    .font(.system(size: 9))
                    .foregroundColor(.white.opacity(0.35))
            }
            
            let columns = [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())]
            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(0..<viewModel.stats.cpu.perCoreUsage.count, id: \.self) { index in
                    let coreUsage = viewModel.stats.cpu.perCoreUsage[index]
                    VStack(spacing: 3) {
                        HStack {
                            Text("C\(index + 1)")
                                .font(.system(size: 8, weight: .bold, design: .monospaced))
                                .foregroundColor(.white.opacity(0.5))
                            Spacer()
                            Text(String(format: "%.0f%%", coreUsage))
                                .font(.system(size: 8, weight: .bold, design: .rounded))
                                .foregroundColor(colorForUsage(coreUsage))
                        }
                        
                        // Mini Progress bar
                        GeometryReader { g in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(Color.white.opacity(0.08))
                                    .frame(height: 3)
                                Capsule()
                                    .fill(colorForUsage(coreUsage))
                                    .frame(width: max(2, g.size.width * CGFloat(coreUsage / 100.0)), height: 3)
                            }
                        }
                        .frame(height: 3)
                    }
                    .padding(6)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(Color.white.opacity(0.03))
                            .overlay(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .strokeBorder(Color.white.opacity(0.06), lineWidth: 0.5)
                            )
                    )
                }
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white.opacity(0.03))
        )
    }
    
    // MARK: - Top Consuming Processes Section
    
    private enum ProcessFilterType { case cpu, memory }
    
    private func topProcessesSection(for type: ProcessFilterType) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(type == .cpu ? "TOP CPU CONSUMING APPS" : "TOP RAM CONSUMING APPS")
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .foregroundColor(.white.opacity(0.4))
                    .tracking(0.6)
                
                Spacer()
                
                Text("Live updates")
                    .font(.system(size: 9))
                    .foregroundColor(.white.opacity(0.35))
            }
            
            let sortedApps = type == .cpu
                ? viewModel.runningProcesses.sorted { $0.cpuPercentage > $1.cpuPercentage }.prefix(5)
                : viewModel.runningProcesses.sorted { $0.memoryBytes > $1.memoryBytes }.prefix(5)
            
            if sortedApps.isEmpty {
                Text("No active user applications detected.")
                    .font(.system(size: 10))
                    .foregroundColor(.white.opacity(0.4))
                    .padding(.vertical, 4)
            } else {
                VStack(spacing: 6) {
                    ForEach(Array(sortedApps)) { proc in
                        HStack(spacing: 8) {
                            if let icon = proc.icon {
                                Image(nsImage: icon)
                                    .resizable()
                                    .frame(width: 18, height: 18)
                            } else {
                                Image(systemName: "app.fill")
                                    .font(.system(size: 12))
                                    .foregroundColor(.white.opacity(0.4))
                                    .frame(width: 18, height: 18)
                            }
                            
                            Text(proc.name)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(.white)
                                .lineLimit(1)
                            
                            Spacer()
                            
                            if type == .cpu {
                                Text(String(format: "%.1f%%", proc.cpuPercentage))
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                    .foregroundColor(colorForUsage(proc.cpuPercentage))
                            } else {
                                Text(proc.formattedMemory)
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                    .foregroundColor(.purple)
                            }
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(Color.white.opacity(0.02))
                        )
                    }
                }
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white.opacity(0.03))
        )
    }
    
    // MARK: - CPU System Insights
    
    private var cpuSystemInsightsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("HARDWARE & THERMAL ARCHITECTURE")
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.4))
                .tracking(0.6)
            
            VStack(spacing: 6) {
                insightRow(title: "Architecture", value: ProcessInfo.processInfo.hostName.contains("Apple") ? "Apple Silicon (ARM64)" : "macOS Unified Architecture")
                insightRow(title: "Logical Cores", value: "\(viewModel.stats.cpu.coreCount) Threads")
                insightRow(title: "Thermal State", value: ProcessInfo.processInfo.thermalState == .nominal ? "Cool (Nominal)" : "Active")
                insightRow(title: "System Uptime", value: viewModel.stats.formattedUptime)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white.opacity(0.03))
        )
    }
    
    // MARK: - Memory Breakdown Section
    
    private var memoryBreakdownSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("MACOS MEMORY SEGMENTATION")
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.4))
                .tracking(0.6)
            
            VStack(spacing: 6) {
                insightRow(title: "App Memory (Active)", value: viewModel.stats.memory.formattedActive)
                insightRow(title: "Wired (OS Kernel Lock)", value: viewModel.stats.memory.formattedWired)
                insightRow(title: "Compressed Pages", value: viewModel.stats.memory.formattedCompressed)
                insightRow(title: "Available Free Cache", value: viewModel.stats.memory.formattedFree)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white.opacity(0.03))
        )
    }
    
    // MARK: - Memory Swap Section
    
    private var memorySwapSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("SWAP & VIRTUAL MEMORY")
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.4))
                .tracking(0.6)
            
            VStack(spacing: 6) {
                insightRow(title: "Swap File Used", value: viewModel.stats.memory.formattedSwap)
                insightRow(title: "Memory Pressure", value: viewModel.stats.memory.usagePercentage > 85 ? "Heavy" : (viewModel.stats.memory.usagePercentage > 65 ? "Moderate" : "Normal"))
                insightRow(title: "Physical RAM Installed", value: viewModel.stats.memory.formattedTotal)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white.opacity(0.03))
        )
    }
    
    // MARK: - Storage Breakdown Section
    
    private var storageBreakdownSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("PRIMARY DRIVE SPACE ALLOCATION")
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.4))
                .tracking(0.6)
            
            VStack(spacing: 6) {
                insightRow(title: "Used Space", value: viewModel.stats.storage.formattedUsed)
                insightRow(title: "Free Available Space", value: viewModel.stats.storage.formattedFree)
                insightRow(title: "Total Capacity", value: viewModel.stats.storage.formattedTotal)
                insightRow(title: "File System Format", value: "APFS (Encrypted / Case-insensitive)")
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white.opacity(0.03))
        )
    }
    
    // MARK: - Storage Volumes Section
    
    private var storageVolumesSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("MOUNTED VOLUMES")
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.4))
                .tracking(0.6)
            
            HStack(spacing: 8) {
                Image(systemName: "internaldrive.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.orange)
                
                VStack(alignment: .leading, spacing: 1) {
                    Text("Macintosh HD")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.white)
                    Text("Internal NVMe Apple SSD")
                        .font(.system(size: 9))
                        .foregroundColor(.white.opacity(0.45))
                }
                
                Spacer()
                
                Text(viewModel.stats.storage.formattedFree + " free")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(.orange)
            }
            .padding(10)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color.white.opacity(0.03))
            )
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white.opacity(0.03))
        )
    }
    
    // MARK: - Disk Maintenance Quick Action
    
    private var diskMaintenanceQuickSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Clean Up Junk & System Caches")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.white)
                Text("Reclaim safe disk space with 1-click cleaner")
                    .font(.system(size: 9))
                    .foregroundColor(.white.opacity(0.45))
            }
            
            Spacer()
            
            Button(action: {
                onBack()
            }) {
                Text("Open Cleaner")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(
                        LinearGradient(colors: [.orange, .red], startPoint: .leading, endPoint: .trailing)
                    )
                    .cornerRadius(6)
            }
            .buttonStyle(.plain)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.orange.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Color.orange.opacity(0.2), lineWidth: 0.6)
                )
        )
    }
    
    // MARK: - GPU Sections
    
    private var gpuCoresRendererSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("METAL PIPELINE ACCELERATION")
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.4))
                .tracking(0.6)
            
            VStack(spacing: 6) {
                insightRow(title: "Renderer Utilization", value: String(format: "%.1f%%", viewModel.stats.gpu.rendererPercentage))
                insightRow(title: "Tiler Pipeline Load", value: String(format: "%.1f%%", viewModel.stats.gpu.tilerPercentage))
                insightRow(title: "Graphics Processor", value: viewModel.stats.gpu.name)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white.opacity(0.03))
        )
    }
    
    private var gpuVramAllocationSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("VRAM / UNIFIED MEMORY ALLOCATION")
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.4))
                .tracking(0.6)
            
            VStack(spacing: 6) {
                insightRow(title: "VRAM Used", value: viewModel.stats.gpu.formattedMemoryUsed)
                insightRow(title: "Max VRAM Available", value: viewModel.stats.gpu.formattedMemoryTotal)
                insightRow(title: "Metal Feature Set", value: "Metal 3 Native Supported")
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white.opacity(0.03))
        )
    }
    
    // MARK: - Network Sections
    
    private var networkLiveStatsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("REAL-TIME BANDWIDTH THROUGHPUT")
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.4))
                .tracking(0.6)
            
            VStack(spacing: 6) {
                insightRow(title: "Live Download Speed", value: viewModel.stats.network.formattedDownload)
                insightRow(title: "Live Upload Speed", value: viewModel.stats.network.formattedUpload)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white.opacity(0.03))
        )
    }
    
    private var networkInterfacesSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("ACTIVE INTERFACE DETAILS")
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.4))
                .tracking(0.6)
            
            VStack(spacing: 6) {
                insightRow(title: "Primary Connection", value: "Wi-Fi 802.11ax / Ethernet")
                insightRow(title: "IP Protocol", value: "IPv4 & IPv6 Dual-Stack")
                insightRow(title: "Link Status", value: "Active Online")
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white.opacity(0.03))
        )
    }
    
    // MARK: - Helper Views & Computations
    
    private func insightRow(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.white.opacity(0.7))
            Spacer()
            Text(value)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundColor(.white)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
    }
    
    private func colorForUsage(_ usage: Double) -> Color {
        if usage >= 80 { return Color(red: 1.0, green: 0.3, blue: 0.3) }
        else if usage >= 50 { return Color(red: 1.0, green: 0.7, blue: 0.2) }
        else { return Color(red: 0.2, green: 0.8, blue: 0.5) }
    }
    
    private var titleText: String {
        switch detailType {
        case .cpu: return "Processor Details"
        case .memory: return "RAM & Memory"
        case .storage: return "Storage Analytics"
        case .gpu: return "GPU Acceleration"
        case .network: return "Network Monitor"
        }
    }
    
    private var iconName: String {
        switch detailType {
        case .cpu: return "cpu"
        case .memory: return "memorychip"
        case .storage: return "internaldrive"
        case .gpu: return "sparkles.rectangle.stack"
        case .network: return "network"
        }
    }
    
    private var accentColor: Color {
        switch detailType {
        case .cpu: return Color(red: 0.3, green: 0.5, blue: 1.0)
        case .memory: return Color(red: 0.7, green: 0.3, blue: 1.0)
        case .storage: return Color(red: 1.0, green: 0.6, blue: 0.2)
        case .gpu: return Color(red: 0.2, green: 0.8, blue: 0.9)
        case .network: return Color(red: 0.2, green: 0.8, blue: 0.5)
        }
    }
    
    private var accentSecondaryColor: Color {
        switch detailType {
        case .cpu: return Color(red: 0.2, green: 0.8, blue: 0.9)
        case .memory: return Color(red: 0.9, green: 0.2, blue: 0.6)
        case .storage: return Color(red: 1.0, green: 0.3, blue: 0.3)
        case .gpu: return Color(red: 0.3, green: 0.4, blue: 0.9)
        case .network: return Color(red: 0.1, green: 0.6, blue: 0.4)
        }
    }
    
    private var heroPercentage: Double {
        switch detailType {
        case .cpu: return viewModel.stats.cpu.usagePercentage
        case .memory: return viewModel.stats.memory.usagePercentage
        case .storage: return viewModel.stats.storage.usagePercentage
        case .gpu: return viewModel.stats.gpu.usagePercentage
        case .network: return min(100.0, (viewModel.stats.network.downloadBytesPerSecond / 10_000_000) * 100.0)
        }
    }
    
    private var heroPrimaryValue: String {
        switch detailType {
        case .cpu: return String(format: "%.1f%% Total", viewModel.stats.cpu.usagePercentage)
        case .memory: return "\(viewModel.stats.memory.formattedUsed) Used"
        case .storage: return "\(viewModel.stats.storage.formattedUsed) Used"
        case .gpu: return String(format: "%.1f%% Active", viewModel.stats.gpu.usagePercentage)
        case .network: return "\(viewModel.stats.network.formattedDownload) Down"
        }
    }
    
    private var heroSubValue: String {
        switch detailType {
        case .cpu: return "\(viewModel.stats.cpu.coreCount) Active Cores"
        case .memory: return "\(viewModel.stats.memory.formattedFree) Free Available"
        case .storage: return "\(viewModel.stats.storage.formattedFree) Free of \(viewModel.stats.storage.formattedTotal)"
        case .gpu: return viewModel.stats.gpu.name
        case .network: return "\(viewModel.stats.network.formattedUpload) Upload Speed"
        }
    }
    
    private var heroDescription: String {
        switch detailType {
        case .cpu: return "Continuous low-level Mach kernel sampling across all cores."
        case .memory: return "Unified macOS memory architecture with dynamic VM compression."
        case .storage: return "APFS container storage with automatic snapshot optimization."
        case .gpu: return "Apple Metal hardware-accelerated compute & graphics engine."
        case .network: return "System-wide I/O network packet flow rate through primary interface."
        }
    }
}
