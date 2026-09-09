//
//  MenuBarView.swift
//  MacMonitor
//

import SwiftUI

public enum MenuBarScreen {
    case overview
    case metricDetail(MetricDetailType)
    case processManager
    case clipboardHistory
    case cacheCleaner
    case settings
}

public struct MenuBarView: View {
    @ObservedObject var viewModel: MonitorViewModel
    @ObservedObject var authService: AuthService = AuthService.shared
    @State private var activeScreen: MenuBarScreen = .overview
    @State private var isHovering = false
    
    public init(viewModel: MonitorViewModel) {
        self.viewModel = viewModel
    }
    
    public var body: some View {
        ZStack(alignment: .top) {
            if !authService.isLoggedIn {
                AuthView()
                    .transition(.asymmetric(insertion: .opacity, removal: .move(edge: .leading).combined(with: .opacity)))
            } else {
                authenticatedContent
                    .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity))
            }
        }
        .frame(width: 360, height: 620, alignment: .top)
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: authService.isLoggedIn)
    }
    
    private var authenticatedContent: some View {
        ZStack(alignment: .top) {
            switch activeScreen {
            case .overview:
                overviewView
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    .transition(.asymmetric(insertion: .opacity, removal: .opacity))
            case .metricDetail(let type):
                MetricDetailView(viewModel: viewModel, detailType: type, onBack: {
                    withAnimation(.easeInOut(duration: 0.2)) { activeScreen = .overview }
                })
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .move(edge: .trailing).combined(with: .opacity)))
            case .processManager:
                ProcessManagerView(viewModel: viewModel, onClose: {
                    withAnimation(.easeInOut(duration: 0.2)) { activeScreen = .overview }
                })
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .move(edge: .trailing).combined(with: .opacity)))
            case .clipboardHistory:
                ClipboardHistoryView(clipboardMonitor: viewModel.clipboardMonitor, onClose: {
                    withAnimation(.easeInOut(duration: 0.2)) { activeScreen = .overview }
                })
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .move(edge: .trailing).combined(with: .opacity)))
            case .cacheCleaner:
                CacheCleanerView(cacheCleaner: viewModel.cacheCleaner, onClose: {
                    withAnimation(.easeInOut(duration: 0.2)) { activeScreen = .overview }
                })
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .move(edge: .trailing).combined(with: .opacity)))
            case .settings:
                SettingsView(viewModel: viewModel, onClose: {
                    withAnimation(.easeInOut(duration: 0.2)) { activeScreen = .overview }
                })
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .move(edge: .trailing).combined(with: .opacity)))
            }
        }
        .frame(width: 360, height: 620, alignment: .top)
        .background(
            ZStack {
                // Deep dark gradient background
                LinearGradient(
                    colors: [
                        Color(red: 0.08, green: 0.08, blue: 0.12),
                        Color(red: 0.05, green: 0.05, blue: 0.08)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                
                // Subtle top accent glow
                RadialGradient(
                    colors: [
                        Color.blue.opacity(0.06),
                        Color.clear
                    ],
                    center: .top,
                    startRadius: 0,
                    endRadius: 300
                )
            }
        )
    }
    
    // MARK: - Overview View
    
    private var overviewView: some View {
        VStack(spacing: 0) {
            headerSection
            
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 10) {
                    cpuCard
                    gpuCard
                    memoryCard
                    networkCard
                    storageCard
                    cacheCleanerCard
                    clipboardCard
                    systemInfoBar
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
            }
            
            footerSection
        }
    }
    
    // MARK: - Header
    
    private var headerSection: some View {
        HStack(alignment: .center) {
            HStack(spacing: 10) {
                // Premium branded icon with glow
                ZStack {
                    // Outer glow ring
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.3, green: 0.5, blue: 1.0),
                                    Color(red: 0.2, green: 0.8, blue: 0.9)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 30, height: 30)
                        .shadow(color: Color.blue.opacity(0.35), radius: 6, x: 0, y: 2)
                    
                    Image(systemName: "gauge.with.dots.needle.bottom.50percent")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text("Mac Monitor")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        
                        if let user = authService.currentUser, user.isTrialActive {
                            HStack(spacing: 2) {
                                Image(systemName: "sparkles")
                                    .font(.system(size: 7, weight: .black))
                                Text("\(user.trialDaysRemaining)d Trial")
                                    .font(.system(size: 8, weight: .heavy, design: .rounded))
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(
                                LinearGradient(colors: [.orange, .pink], startPoint: .leading, endPoint: .trailing)
                            )
                            .cornerRadius(4)
                        }
                    }
                    
                    Text("System Overview")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.white.opacity(0.45))
                }
            }
            
            Spacer()
            
            HStack(spacing: 8) {
                premiumHeaderButton(icon: "note.text", action: {
                    QuickNoteWindowController.shared.toggle()
                })
                premiumHeaderButton(icon: "sparkles", action: {
                    withAnimation(.easeInOut(duration: 0.2)) { activeScreen = .cacheCleaner }
                })
                premiumHeaderButton(icon: "doc.on.clipboard.fill", action: {
                    withAnimation(.easeInOut(duration: 0.2)) { activeScreen = .clipboardHistory }
                })
                premiumHeaderButton(icon: "app.badge.checkmark.fill", action: {
                    withAnimation(.easeInOut(duration: 0.2)) { activeScreen = .processManager }
                })
                premiumHeaderButton(icon: "arrow.clockwise", action: { viewModel.refreshNow() })
                premiumHeaderButton(icon: "gearshape.fill", action: {
                    withAnimation(.easeInOut(duration: 0.2)) { activeScreen = .settings }
                })
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            Color.white.opacity(0.03)
        )
        .overlay(alignment: .bottom) {
            // Subtle divider line with gradient
            LinearGradient(
                colors: [Color.clear, Color.white.opacity(0.08), Color.clear],
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(height: 0.5)
        }
    }
    
    private func premiumHeaderButton(icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.white.opacity(0.5))
                .frame(width: 28, height: 28)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color.white.opacity(0.06))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.08), lineWidth: 0.5)
                        )
                )
        }
        .buttonStyle(.plain)
    }
    
    // MARK: - CPU Card
    
    private var cpuCard: some View {
        premiumCard(
            title: "CPU",
            iconName: "cpu",
            gradient: [Color(red: 0.0, green: 0.5, blue: 1.0), Color(red: 0.0, green: 0.7, blue: 1.0)],
            mainMetric: String(format: "%.0f%%", viewModel.stats.cpu.usagePercentage),
            subMetric: "\(viewModel.stats.cpu.coreCount) Cores · \(cpuStatusText)",
            onTap: {
                withAnimation(.easeInOut(duration: 0.2)) { activeScreen = .metricDetail(.cpu) }
            }
        ) {
            VStack(spacing: 8) {
                // Exact matching discrete vertical bar histogram graph
                HistogramBarStripView(
                    history: viewModel.cpuHistory,
                    barColor: Color(red: 0.0, green: 0.48, blue: 1.0),
                    barWidth: 2.0,
                    barSpacing: 1.5,
                    height: 20
                )
            }
        }
    }
    
    private var cpuStatusText: String {
        let usage = viewModel.stats.cpu.usagePercentage
        if usage > 85 { return "Heavy Load" }
        else if usage > 50 { return "Moderate" }
        else { return "Idle" }
    }
    
    private var cpuProgressColors: [Color] {
        let usage = viewModel.stats.cpu.usagePercentage
        if usage > 85 { return [Color(red: 1.0, green: 0.4, blue: 0.3), Color(red: 1.0, green: 0.2, blue: 0.2)] }
        else if usage > 50 { return [Color(red: 1.0, green: 0.7, blue: 0.2), Color(red: 1.0, green: 0.5, blue: 0.2)] }
        else { return [Color(red: 0.3, green: 0.5, blue: 1.0), Color(red: 0.2, green: 0.8, blue: 0.9)] }
    }
    
    // MARK: - GPU Card
    
    private var gpuCard: some View {
        premiumCard(
            title: "GPU",
            iconName: "square.stack.3d.up.fill",
            gradient: [Color(red: 0.75, green: 0.35, blue: 0.95), Color(red: 0.55, green: 0.25, blue: 0.95)],
            mainMetric: String(format: "%.0f%%", viewModel.stats.gpu.usagePercentage),
            subMetric: "\(viewModel.stats.gpu.name) · \(gpuStatusText)",
            onTap: {
                withAnimation(.easeInOut(duration: 0.2)) { activeScreen = .metricDetail(.gpu) }
            }
        ) {
            VStack(spacing: 8) {
                HistogramBarStripView(
                    history: viewModel.gpuHistory,
                    barColor: Color(red: 0.75, green: 0.35, blue: 0.95),
                    barWidth: 2.0,
                    barSpacing: 1.5,
                    height: 20
                )
                
                if viewModel.stats.gpu.memoryUsedBytes > 0 {
                    HStack {
                        Text("VRAM in Use")
                            .font(.system(size: 10))
                            .foregroundColor(.white.opacity(0.5))
                        
                        Spacer()
                        
                        Text(viewModel.stats.gpu.formattedMemoryUsed)
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .foregroundColor(.white.opacity(0.85))
                    }
                    .padding(.top, 2)
                }
            }
        }
    }
    
    private var gpuStatusText: String {
        let usage = viewModel.stats.gpu.usagePercentage
        if usage > 85 { return "Heavy Load" }
        else if usage > 50 { return "Moderate" }
        else { return "Normal" }
    }
    
    private var gpuProgressColors: [Color] {
        let usage = viewModel.stats.gpu.usagePercentage
        if usage > 85 { return [Color(red: 1.0, green: 0.4, blue: 0.3), Color(red: 1.0, green: 0.2, blue: 0.2)] }
        else if usage > 50 { return [Color(red: 1.0, green: 0.7, blue: 0.2), Color(red: 1.0, green: 0.5, blue: 0.2)] }
        else { return [Color(red: 0.85, green: 0.4, blue: 1.0), Color(red: 0.55, green: 0.25, blue: 0.95)] }
    }
    
    // MARK: - Memory Card
    
    private var memoryCard: some View {
        premiumCard(
            title: "Memory",
            iconName: "memorychip",
            gradient: [Color(red: 0.2, green: 0.8, blue: 0.5), Color(red: 0.1, green: 0.9, blue: 0.7)],
            mainMetric: String(format: "%.1f%%", viewModel.stats.memory.usagePercentage),
            subMetric: "\(viewModel.stats.memory.formattedUsed) of \(viewModel.stats.memory.formattedTotal)",
            onTap: {
                withAnimation(.easeInOut(duration: 0.2)) { activeScreen = .metricDetail(.memory) }
            }
        ) {
            HStack(spacing: 14) {
                CircularProgressView(
                    percentage: viewModel.stats.memory.usagePercentage,
                    size: 58,
                    lineWidth: 5.5,
                    tintGradient: memoryGaugeColors
                )
                
                VStack(alignment: .leading, spacing: 6) {
                    memoryDetailRow(
                        label: "Used",
                        value: viewModel.stats.memory.formattedUsed,
                        color: Color(red: 0.2, green: 0.8, blue: 0.5)
                    )
                    memoryDetailRow(
                        label: "Free",
                        value: viewModel.stats.memory.formattedFree,
                        color: .white.opacity(0.3)
                    )
                    
                    Text("of \(viewModel.stats.memory.formattedTotal)")
                        .font(.system(size: 9, weight: .regular))
                        .foregroundColor(.white.opacity(0.35))
                }
                
                Spacer()
                
                // Quick Top RAM apps shortcut
                if let topApp = viewModel.runningProcesses.first {
                    VStack(alignment: .trailing, spacing: 3) {
                        Text("TOP CONSUMER")
                            .font(.system(size: 7, weight: .bold))
                            .foregroundColor(.white.opacity(0.35))
                        
                        HStack(spacing: 4) {
                            if let icon = topApp.icon {
                                Image(nsImage: icon)
                                    .resizable()
                                    .frame(width: 12, height: 12)
                            }
                            Text(topApp.name)
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(.white.opacity(0.85))
                                .lineLimit(1)
                        }
                        
                        Text(topApp.formattedMemory)
                            .font(.system(size: 9, weight: .semibold, design: .monospaced))
                            .foregroundColor(Color(red: 1.0, green: 0.7, blue: 0.2))
                    }
                }
            }
        }
    }
    
    private var memoryGaugeColors: [Color] {
        let usage = viewModel.stats.memory.usagePercentage
        if usage > 85 { return [Color(red: 1.0, green: 0.4, blue: 0.3), Color(red: 1.0, green: 0.2, blue: 0.2)] }
        else if usage > 70 { return [Color(red: 1.0, green: 0.7, blue: 0.2), Color(red: 1.0, green: 0.5, blue: 0.2)] }
        else { return [Color(red: 0.2, green: 0.8, blue: 0.5), Color(red: 0.1, green: 0.9, blue: 0.7)] }
    }
    
    private func memoryDetailRow(label: String, value: String, color: Color) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)
            
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(.white.opacity(0.5))
                .frame(width: 30, alignment: .leading)
            
            Text(value)
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .foregroundColor(.white.opacity(0.9))
        }
    }
    
    // MARK: - Network Speed Card
    
    private var networkCard: some View {
        premiumCard(
            title: "Network",
            iconName: "network",
            gradient: [Color(red: 1.0, green: 0.6, blue: 0.2), Color(red: 1.0, green: 0.4, blue: 0.3)],
            mainMetric: nil,
            subMetric: "Activity & Throughput",
            onTap: {
                withAnimation(.easeInOut(duration: 0.2)) { activeScreen = .metricDetail(.network) }
            }
        ) {
            VStack(spacing: 10) {
                // Speed indicators
                HStack(spacing: 0) {
                    // Download
                    HStack(spacing: 6) {
                        ZStack {
                            Circle()
                                .fill(Color(red: 0.2, green: 0.8, blue: 0.5).opacity(0.15))
                                .frame(width: 22, height: 22)
                            Image(systemName: "arrow.down")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(Color(red: 0.2, green: 0.8, blue: 0.5))
                        }
                        
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Download")
                                .font(.system(size: 8, weight: .medium))
                                .foregroundColor(.white.opacity(0.4))
                            Text(viewModel.stats.network.formattedDownload)
                                .font(.system(size: 13, weight: .bold, design: .monospaced))
                                .foregroundColor(Color(red: 0.3, green: 0.9, blue: 0.6))
                                .contentTransition(.numericText())
                                .animation(.easeInOut(duration: 0.3), value: viewModel.stats.network.formattedDownload)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    
                    // Divider
                    Rectangle()
                        .fill(Color.white.opacity(0.06))
                        .frame(width: 1, height: 30)
                    
                    // Upload
                    HStack(spacing: 6) {
                        ZStack {
                            Circle()
                                .fill(Color(red: 0.3, green: 0.5, blue: 1.0).opacity(0.15))
                                .frame(width: 22, height: 22)
                            Image(systemName: "arrow.up")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(Color(red: 0.3, green: 0.5, blue: 1.0))
                        }
                        
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Upload")
                                .font(.system(size: 8, weight: .medium))
                                .foregroundColor(.white.opacity(0.4))
                            Text(viewModel.stats.network.formattedUpload)
                                .font(.system(size: 13, weight: .bold, design: .monospaced))
                                .foregroundColor(Color(red: 0.4, green: 0.6, blue: 1.0))
                                .contentTransition(.numericText())
                                .animation(.easeInOut(duration: 0.3), value: viewModel.stats.network.formattedUpload)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, 12)
                }
                
                // Network speed history graph
                NetworkSpeedGraphView(
                    downloadHistory: viewModel.downloadHistory,
                    uploadHistory: viewModel.uploadHistory
                )
                .frame(height: 36)
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                
                // Legend
                HStack(spacing: 14) {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(Color(red: 0.2, green: 0.8, blue: 0.5))
                            .frame(width: 5, height: 5)
                        Text("Download")
                            .font(.system(size: 8, weight: .medium))
                            .foregroundColor(.white.opacity(0.4))
                    }
                    HStack(spacing: 4) {
                        Circle()
                            .fill(Color(red: 0.3, green: 0.5, blue: 1.0))
                            .frame(width: 5, height: 5)
                        Text("Upload")
                            .font(.system(size: 8, weight: .medium))
                            .foregroundColor(.white.opacity(0.4))
                    }
                    Spacer()
                }
            }
        }
    }
    
    // MARK: - Storage Card
    
    private var storageCard: some View {
        premiumCard(
            title: "Storage",
            iconName: "internaldrive.fill",
            gradient: [Color(red: 0.6, green: 0.3, blue: 1.0), Color(red: 0.4, green: 0.2, blue: 0.9)],
            mainMetric: String(format: "%.1f%%", viewModel.stats.storage.usagePercentage),
            subMetric: "\(viewModel.stats.storage.formattedFree) available",
            onTap: {
                withAnimation(.easeInOut(duration: 0.2)) { activeScreen = .metricDetail(.storage) }
            }
        ) {
            VStack(alignment: .leading, spacing: 6) {
                GradientProgressBar(
                    value: viewModel.stats.storage.usagePercentage,
                    colors: [Color(red: 0.6, green: 0.3, blue: 1.0), Color(red: 0.4, green: 0.2, blue: 0.9)],
                    height: 6
                )
                
                HStack {
                    Text(viewModel.stats.storage.formattedUsed)
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundColor(.white.opacity(0.5))
                    
                    Spacer()
                    
                    Text(viewModel.stats.storage.formattedTotal)
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundColor(.white.opacity(0.5))
                }
            }
        }
    }
    
    // MARK: - Cache Cleaner Card
    
    private var cacheCleanerCard: some View {
        premiumCard(
            title: "System Cache Cleaner",
            iconName: "sparkles",
            gradient: [Color(red: 1.0, green: 0.5, blue: 0.2), Color(red: 0.9, green: 0.3, blue: 0.2)],
            mainMetric: viewModel.cacheCleaner.formattedTotalSelectedSize,
            subMetric: "junk scan result"
        ) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(viewModel.cacheCleaner.isCleaning ? "Cleaning system cache..." : "Reclaim disk space from logs & caches")
                        .font(.system(size: 10))
                        .foregroundColor(.white.opacity(0.65))
                }
                
                Spacer()
                
                Button(action: {
                    withAnimation(.easeInOut(duration: 0.2)) { activeScreen = .cacheCleaner }
                }) {
                    Text("Clean Junk")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            LinearGradient(colors: [.orange, .red], startPoint: .leading, endPoint: .trailing)
                        )
                        .cornerRadius(5)
                }
                .buttonStyle(.plain)
            }
        }
    }
    
    // MARK: - Clipboard Card
    
    private var clipboardCard: some View {
        premiumCard(
            title: "Clipboard Manager",
            iconName: "doc.on.clipboard.fill",
            gradient: [Color(red: 0.2, green: 0.6, blue: 1.0), Color(red: 0.1, green: 0.4, blue: 0.9)],
            mainMetric: "\(viewModel.clipboardMonitor.items.count)",
            subMetric: "clips stored"
        ) {
            VStack(alignment: .leading, spacing: 6) {
                if let lastItem = viewModel.clipboardMonitor.items.first {
                    HStack(spacing: 8) {
                        Text(lastItem.text)
                            .font(.system(size: 10, design: .monospaced))
                            .lineLimit(2)
                            .foregroundColor(.white.opacity(0.85))
                        
                        Spacer()
                        
                        Button(action: {
                            viewModel.clipboardMonitor.copyToClipboard(text: lastItem.text)
                        }) {
                            Text("Copy")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(Color.blue)
                                .cornerRadius(4)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(6)
                    .background(Color.white.opacity(0.04))
                    .cornerRadius(6)
                } else {
                    Text("No clips recorded yet. Copy text to see it here.")
                        .font(.system(size: 10))
                        .foregroundColor(.white.opacity(0.4))
                }
            }
        }
    }
    

    // MARK: - System Info Bar (Battery / Uptime)
    
    private var systemInfoBar: some View {
        VStack(spacing: 10) {
            HStack(spacing: 0) {
                // Battery / Power
                VStack(spacing: 5) {
                    ZStack {
                        Circle()
                            .fill(batteryIconColor.opacity(0.12))
                            .frame(width: 26, height: 26)
                        
                        if viewModel.stats.battery.isPresent {
                            Image(systemName: viewModel.stats.battery.isCharging ? "battery.100.bolt" : batteryIcon)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(viewModel.stats.battery.isCharging ? Color(red: 0.2, green: 0.8, blue: 0.5) : batteryIconColor)
                        } else {
                            Image(systemName: "powerplug.fill")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(Color(red: 0.2, green: 0.8, blue: 0.5))
                        }
                    }
                    
                    if viewModel.stats.battery.isPresent {
                        Text(String(format: "%.0f%%", viewModel.stats.battery.percentage))
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundColor(.white.opacity(0.9))
                        
                        Text(viewModel.stats.battery.isCharging ? "Charging" : "Battery")
                            .font(.system(size: 8, weight: .medium))
                            .foregroundColor(.white.opacity(0.4))
                    } else {
                        Text("AC")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundColor(.white.opacity(0.9))
                        
                        Text("Power")
                            .font(.system(size: 8, weight: .medium))
                            .foregroundColor(.white.opacity(0.4))
                    }
                }
                .frame(maxWidth: .infinity)
                
                // Divider
                Rectangle()
                    .fill(Color.white.opacity(0.06))
                    .frame(width: 1, height: 40)
                
                // Uptime
                VStack(spacing: 5) {
                    ZStack {
                        Circle()
                            .fill(Color.cyan.opacity(0.12))
                            .frame(width: 26, height: 26)
                        
                        Image(systemName: "clock.fill")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(.cyan)
                    }
                    
                    Text(viewModel.stats.formattedUptime)
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundColor(.white.opacity(0.9))
                    
                    Text("Uptime")
                        .font(.system(size: 8, weight: .medium))
                        .foregroundColor(.white.opacity(0.4))
                }
                .frame(maxWidth: .infinity)
            }
            
            // Battery Health & Cycle Count Details (if present)
            if viewModel.stats.battery.isPresent {
                Divider()
                    .overlay(Color.white.opacity(0.06))
                
                HStack(spacing: 0) {
                    // Battery Health
                    if let health = viewModel.stats.battery.healthPercentage {
                        HStack(spacing: 6) {
                            Image(systemName: "heart.fill")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(batteryHealthColor(health))
                            
                            VStack(alignment: .leading, spacing: 1) {
                                Text("Health")
                                    .font(.system(size: 8, weight: .medium))
                                    .foregroundColor(.white.opacity(0.4))
                                Text(String(format: "%.0f%%", health))
                                    .font(.system(size: 10, weight: .bold, design: .rounded))
                                    .foregroundColor(.white.opacity(0.9))
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .center)
                    }
                    
                    if viewModel.stats.battery.healthPercentage != nil && viewModel.stats.battery.cycleCount != nil {
                        Rectangle()
                            .fill(Color.white.opacity(0.06))
                            .frame(width: 1, height: 20)
                    }
                    
                    // Cycle Count
                    if let cycles = viewModel.stats.battery.cycleCount {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(.indigo)
                            
                            VStack(alignment: .leading, spacing: 1) {
                                Text("Cycles")
                                    .font(.system(size: 8, weight: .medium))
                                    .foregroundColor(.white.opacity(0.4))
                                Text("\(cycles)")
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .foregroundColor(.white.opacity(0.9))
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .center)
                    }
                }
                .padding(.top, 2)
            }
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 10)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.white.opacity(0.04))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.white.opacity(0.06), lineWidth: 0.5)
        )
    }
    
    private func batteryHealthColor(_ health: Double) -> Color {
        if health >= 80 {
            return Color(red: 0.2, green: 0.8, blue: 0.5)
        } else if health >= 60 {
            return Color(red: 1.0, green: 0.7, blue: 0.2)
        } else {
            return Color(red: 1.0, green: 0.3, blue: 0.3)
        }
    }
    
    private var batteryIcon: String {
        let pct = viewModel.stats.battery.percentage
        if pct > 75 { return "battery.100" }
        else if pct > 50 { return "battery.75" }
        else if pct > 25 { return "battery.50" }
        else { return "battery.25" }
    }
    
    private var batteryIconColor: Color {
        let pct = viewModel.stats.battery.percentage
        if pct <= 20 { return Color(red: 1.0, green: 0.3, blue: 0.3) }
        else if pct <= 50 { return Color(red: 1.0, green: 0.7, blue: 0.2) }
        else { return Color(red: 0.2, green: 0.8, blue: 0.5) }
    }
    
    // MARK: - Footer
    
    private var footerSection: some View {
        HStack {
            HStack(spacing: 4) {
                Circle()
                    .fill(Color(red: 0.2, green: 0.8, blue: 0.5))
                    .frame(width: 5, height: 5)
                Text("Updated \(timeAgo)")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundColor(.white.opacity(0.4))
            }
            
            Spacer()
            
            Text("v1.0")
                .font(.system(size: 9, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.2))
            
            Spacer()
            
            Button(action: { NSApplication.shared.terminate(nil) }) {
                HStack(spacing: 4) {
                    Image(systemName: "power")
                        .font(.system(size: 9, weight: .bold))
                    Text("Quit")
                        .font(.system(size: 10, weight: .semibold))
                }
                .foregroundColor(Color(red: 1.0, green: 0.35, blue: 0.35).opacity(0.8))
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Color(red: 1.0, green: 0.3, blue: 0.3).opacity(0.1))
                )
            }
            .buttonStyle(.plain)
            .keyboardShortcut("q", modifiers: .command)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color.white.opacity(0.02))
        .overlay(alignment: .top) {
            LinearGradient(
                colors: [Color.clear, Color.white.opacity(0.06), Color.clear],
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(height: 0.5)
        }
    }
    
    private var timeAgo: String {
        let interval = Date().timeIntervalSince(viewModel.stats.timestamp)
        if interval < 2 { return "just now" }
        else if interval < 60 { return "\(Int(interval))s ago" }
        else { return "\(Int(interval / 60))m ago" }
    }
    
    // MARK: - Premium Card Builder
    
    private func premiumCard<Content: View>(
        title: String,
        iconName: String,
        gradient: [Color],
        mainMetric: String?,
        subMetric: String? = nil,
        onTap: (() -> Void)? = nil,
        @ViewBuilder content: () -> Content
    ) -> some View {
        Button(action: {
            onTap?()
        }) {
            VStack(alignment: .leading, spacing: 10) {
                // Card header
                HStack(alignment: .center, spacing: 8) {
                    // Icon badge with glow
                    ZStack {
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(
                                LinearGradient(colors: gradient, startPoint: .topLeading, endPoint: .bottomTrailing)
                                    .opacity(0.15)
                            )
                            .frame(width: 26, height: 26)
                        
                        Image(systemName: iconName)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(
                                LinearGradient(colors: gradient, startPoint: .topLeading, endPoint: .bottomTrailing)
                            )
                    }
                    
                    Text(title)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white.opacity(0.6))
                    
                    if onTap != nil {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(.white.opacity(0.3))
                    }
                    
                    Spacer()
                    
                    if let mainMetric = mainMetric {
                        Text(mainMetric)
                            .font(.system(size: 22, weight: .heavy, design: .rounded))
                            .foregroundStyle(
                                LinearGradient(colors: [.white, .white.opacity(0.7)], startPoint: .top, endPoint: .bottom)
                            )
                            .contentTransition(.numericText())
                            .animation(.easeInOut(duration: 0.3), value: mainMetric)
                    }
                }
                
                // Content slot
                content()
                
                // Sub-metric
                if let subMetric = subMetric {
                    HStack {
                        Text(subMetric)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.white.opacity(0.4))
                        
                        if onTap != nil {
                            Spacer()
                            Text("Details →")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(gradient[0].opacity(0.8))
                        }
                    }
                }
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.white.opacity(0.04))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [gradient[0].opacity(0.2), Color.white.opacity(0.06)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.5
                    )
            )
        }
        .buttonStyle(.plain)
        .disabled(onTap == nil)
    }
}
