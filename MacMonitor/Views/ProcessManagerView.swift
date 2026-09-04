//
//  ProcessManagerView.swift
//  MacMonitor
//

import SwiftUI
import AppKit

// MARK: - Sort Option

private enum ProcessSortOption: String, CaseIterable {
    case memory = "Memory"
    case name = "Name"
    case cpu = "CPU"
    
    var icon: String {
        switch self {
        case .memory: return "memorychip"
        case .name: return "textformat"
        case .cpu: return "cpu"
        }
    }
}

public struct ProcessManagerView: View {
    @ObservedObject var viewModel: MonitorViewModel
    @Environment(\.dismiss) private var dismiss
    public var onClose: (() -> Void)? = nil
    @State private var searchText: String = ""
    @State private var processToQuit: AppProcessInfo? = nil
    @State private var showQuitConfirmation: Bool = false
    @State private var sortOption: ProcessSortOption = .memory
    @State private var hoveredProcessId: pid_t? = nil
    @State private var headerAnimationPhase: CGFloat = 0
    
    @State private var isAccessibilityGranted: Bool = ProcessMonitor.isAccessibilityGranted
    
    public init(viewModel: MonitorViewModel, onClose: (() -> Void)? = nil) {
        self.viewModel = viewModel
        self.onClose = onClose
    }
    
    var filteredProcesses: [AppProcessInfo] {
        var result: [AppProcessInfo]
        if searchText.trimmingCharacters(in: .whitespaces).isEmpty {
            result = viewModel.runningProcesses
        } else {
            result = viewModel.runningProcesses.filter { proc in
                proc.name.localizedCaseInsensitiveContains(searchText) ||
                (proc.bundleIdentifier?.localizedCaseInsensitiveContains(searchText) ?? false)
            }
        }
        
        switch sortOption {
        case .memory:
            result.sort { $0.memoryBytes > $1.memoryBytes }
        case .name:
            result.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        case .cpu:
            result.sort { $0.cpuPercentage > $1.cpuPercentage }
        }
        
        return result
    }
    
    private var totalMemoryUsed: String {
        let totalBytes = viewModel.runningProcesses.reduce(UInt64(0)) { $0 + $1.memoryBytes }
        return ByteCountFormatter.string(fromByteCount: Int64(totalBytes), countStyle: .memory)
    }
    
    public var body: some View {
        ZStack {
            // Main content
            VStack(spacing: 0) {
                headerSection
                
                // Accessibility Permission Banner if not granted
                if !isAccessibilityGranted {
                    accessibilityBanner
                }
                
                searchAndSortSection
                
                // Gradient separator
                LinearGradient(
                    colors: [Color.clear, Color.indigo.opacity(0.2), Color.purple.opacity(0.15), Color.clear],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .frame(height: 1)
                
                processListSection
                
                footerSection
            }
            
            // Quit confirmation overlay
            if processToQuit != nil {
                quitConfirmationOverlay
                    .transition(.opacity.combined(with: .scale(scale: 0.95)))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(backgroundView)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .onAppear {
            isAccessibilityGranted = ProcessMonitor.isAccessibilityGranted
            withAnimation(.linear(duration: 4).repeatForever(autoreverses: true)) {
                headerAnimationPhase = 1
            }
        }
    }
    
    // MARK: - Background
    
    private var backgroundView: some View {
        ZStack {
            Color(red: 0.06, green: 0.06, blue: 0.10)
            
            // Ambient top-left glow
            RadialGradient(
                colors: [Color.indigo.opacity(0.12), Color.clear],
                center: .topLeading,
                startRadius: 0,
                endRadius: 300
            )
            
            // Ambient bottom-right glow
            RadialGradient(
                colors: [Color.purple.opacity(0.06), Color.clear],
                center: .bottomTrailing,
                startRadius: 0,
                endRadius: 250
            )
        }
    }
    
    // MARK: - Header
    
    private var headerSection: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center) {
                // Animated icon
                ZStack {
                    // Glow backdrop
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [Color.indigo.opacity(0.5), Color.purple.opacity(0.2), Color.clear],
                                center: .center,
                                startRadius: 0,
                                endRadius: 22
                            )
                        )
                        .frame(width: 44, height: 44)
                        .blur(radius: 4)
                    
                    // Icon container
                    ZStack {
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color(red: 0.38, green: 0.32, blue: 0.95),
                                        Color(red: 0.58, green: 0.28, blue: 0.92)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 34, height: 34)
                            .shadow(color: Color.indigo.opacity(0.4), radius: 8, x: 0, y: 3)
                        
                        Image(systemName: "square.grid.2x2.fill")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.white)
                            .symbolRenderingMode(.hierarchical)
                    }
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("Activity Monitor")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    
                    HStack(spacing: 6) {
                        // Live dot
                        Circle()
                            .fill(Color(red: 0.2, green: 0.9, blue: 0.5))
                            .frame(width: 5, height: 5)
                            .shadow(color: Color(red: 0.2, green: 0.9, blue: 0.5).opacity(0.6), radius: 3, x: 0, y: 0)
                        
                        Text("\(viewModel.runningProcesses.count) Apps")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(.white.opacity(0.45))
                        
                        Text("·")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.white.opacity(0.2))
                        
                        Text(totalMemoryUsed)
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .foregroundColor(.indigo.opacity(0.8))
                    }
                }
                
                Spacer()
                
                Button(action: {
                    if let onClose = onClose {
                        onClose()
                    } else {
                        dismiss()
                    }
                }) {
                    ZStack {
                        Circle()
                            .fill(Color.white.opacity(0.06))
                            .frame(width: 28, height: 28)
                        
                        Image(systemName: "xmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.white.opacity(0.45))
                    }
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 18)
            .padding(.top, 16)
            .padding(.bottom, 14)
        }
        .background(
            ZStack {
                // Animated gradient shimmer
                LinearGradient(
                    colors: [
                        Color.indigo.opacity(0.06),
                        Color.purple.opacity(0.04),
                        Color.indigo.opacity(0.08),
                        Color.clear
                    ],
                    startPoint: UnitPoint(x: headerAnimationPhase, y: 0),
                    endPoint: UnitPoint(x: headerAnimationPhase + 0.5, y: 1)
                )
            }
        )
    }
    
    // MARK: - Accessibility Banner
    
    private var accessibilityBanner: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(Color.orange.opacity(0.15))
                    .frame(width: 26, height: 26)
                
                Image(systemName: "lock.shield.fill")
                    .foregroundColor(.orange)
                    .font(.system(size: 12, weight: .semibold))
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text("Accessibility Required")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white.opacity(0.9))
                Text("Enable to manage running applications")
                    .font(.system(size: 8.5, weight: .medium))
                    .foregroundColor(.white.opacity(0.45))
            }
            
            Spacer()
            
            Button(action: {
                ProcessMonitor.requestAccessibilityPermission()
            }) {
                Text("Enable")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(.black)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Color.orange, Color(red: 1.0, green: 0.65, blue: 0.2)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                    )
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.orange.opacity(0.06))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(Color.orange.opacity(0.12), lineWidth: 0.5)
                )
        )
        .padding(.horizontal, 14)
        .padding(.bottom, 6)
    }
    
    // MARK: - Search & Sort
    
    private var searchAndSortSection: some View {
        VStack(spacing: 8) {
            // Search bar
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.white.opacity(0.35))
                
                TextField("Search apps...", text: $searchText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundColor(.white)
                
                if !searchText.isEmpty {
                    Button(action: { searchText = "" }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 12))
                            .foregroundColor(.white.opacity(0.3))
                    }
                    .buttonStyle(.plain)
                    .transition(.scale.combined(with: .opacity))
                }
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.white.opacity(0.05))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.06), lineWidth: 0.5)
                    )
            )
            
            // Sort pills
            HStack(spacing: 4) {
                Text("SORT BY")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundColor(.white.opacity(0.25))
                    .tracking(0.8)
                
                Spacer()
                
                ForEach(ProcessSortOption.allCases, id: \.rawValue) { option in
                    sortPill(option)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 10)
    }
    
    private func sortPill(_ option: ProcessSortOption) -> some View {
        Button(action: {
            withAnimation(.easeInOut(duration: 0.2)) {
                sortOption = option
            }
        }) {
            HStack(spacing: 4) {
                Image(systemName: option.icon)
                    .font(.system(size: 8, weight: .bold))
                
                Text(option.rawValue)
                    .font(.system(size: 9, weight: .semibold))
            }
            .foregroundColor(sortOption == option ? .white : .white.opacity(0.4))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(sortOption == option
                          ? LinearGradient(colors: [Color.indigo.opacity(0.4), Color.purple.opacity(0.3)], startPoint: .topLeading, endPoint: .bottomTrailing)
                          : LinearGradient(colors: [Color.white.opacity(0.04), Color.white.opacity(0.04)], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .strokeBorder(
                                sortOption == option ? Color.indigo.opacity(0.3) : Color.white.opacity(0.06),
                                lineWidth: 0.5
                            )
                    )
            )
        }
        .buttonStyle(.plain)
    }
    
    // MARK: - Process List
    
    private var processListSection: some View {
        ScrollView(.vertical, showsIndicators: true) {
            LazyVStack(spacing: 3) {
                ForEach(filteredProcesses) { proc in
                    processRow(proc)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
        }
    }
    
    private func processRow(_ proc: AppProcessInfo) -> some View {
        let isHovered = hoveredProcessId == proc.pid
        let memMB = Double(proc.memoryBytes) / (1024.0 * 1024.0)
        // Scale relative to 2GB max for the bar
        let memPercent = min(memMB / 2048.0, 1.0)
        
        return HStack(spacing: 10) {
            // App Icon with container
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color.white.opacity(isHovered ? 0.08 : 0.04))
                    .frame(width: 32, height: 32)
                
                if let icon = proc.icon {
                    Image(nsImage: icon)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 22, height: 22)
                } else {
                    Image(systemName: "app.fill")
                        .font(.system(size: 14))
                        .foregroundColor(.white.opacity(0.35))
                }
            }
            
            // App info
            VStack(alignment: .leading, spacing: 3) {
                Text(proc.name)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundColor(.white.opacity(0.92))
                    .lineLimit(1)
                
                // Inline memory bar
                HStack(spacing: 6) {
                    // Mini progress bar
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 2, style: .continuous)
                                .fill(Color.white.opacity(0.06))
                            
                            RoundedRectangle(cornerRadius: 2, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: memoryBarGradient(bytes: proc.memoryBytes),
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: max(geo.size.width * memPercent, 2))
                        }
                    }
                    .frame(width: 50, height: 3)
                    
                    Text("PID \(proc.pid)")
                        .font(.system(size: 8, weight: .medium, design: .monospaced))
                        .foregroundColor(.white.opacity(0.25))
                }
            }
            
            Spacer()
            
            // Memory badge
            VStack(alignment: .trailing, spacing: 1) {
                Text(proc.formattedMemory)
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundColor(memoryColor(bytes: proc.memoryBytes))
                
                Text(memoryLabel(bytes: proc.memoryBytes))
                    .font(.system(size: 7, weight: .bold))
                    .foregroundColor(memoryColor(bytes: proc.memoryBytes).opacity(0.5))
                    .tracking(0.3)
            }
            .frame(width: 70, alignment: .trailing)
            
            // Action button
            if proc.isTerminable {
                Button(action: {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        processToQuit = proc
                    }
                }) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(
                                isHovered
                                ? Color(red: 1.0, green: 0.3, blue: 0.3).opacity(0.2)
                                : Color(red: 1.0, green: 0.3, blue: 0.3).opacity(0.1)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .strokeBorder(
                                        Color(red: 1.0, green: 0.3, blue: 0.3).opacity(isHovered ? 0.35 : 0.15),
                                        lineWidth: 0.5
                                    )
                            )
                            .frame(width: 38, height: 26)
                        
                        Image(systemName: "xmark")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(Color(red: 1.0, green: 0.4, blue: 0.4))
                    }
                }
                .buttonStyle(.plain)
            } else {
                HStack(spacing: 3) {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 7, weight: .semibold))
                    Text("System")
                        .font(.system(size: 8, weight: .medium))
                }
                .foregroundColor(.white.opacity(0.2))
                .frame(width: 50, alignment: .center)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(
                    isHovered
                    ? Color.white.opacity(0.06)
                    : Color.white.opacity(0.025)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(
                            isHovered ? Color.white.opacity(0.08) : Color.clear,
                            lineWidth: 0.5
                        )
                )
        )
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                hoveredProcessId = hovering ? proc.pid : nil
            }
        }
    }
    
    // MARK: - Footer
    
    private var footerSection: some View {
        HStack {
            HStack(spacing: 5) {
                Image(systemName: "info.circle.fill")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundColor(.white.opacity(0.2))
                
                Text("Sorted by \(sortOption.rawValue.lowercased())")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundColor(.white.opacity(0.25))
            }
            
            Spacer()
            
            Text("\(filteredProcesses.count) of \(viewModel.runningProcesses.count) apps")
                .font(.system(size: 9, weight: .medium, design: .monospaced))
                .foregroundColor(.white.opacity(0.25))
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
    
    // MARK: - Quit Confirmation Overlay
    
    private var quitConfirmationOverlay: some View {
        ZStack {
            // Blurred backdrop
            Color.black.opacity(0.6)
                .ignoresSafeArea()
            
            if let proc = processToQuit {
                VStack(spacing: 18) {
                    // Warning icon with glow
                    ZStack {
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [Color.red.opacity(0.3), Color.clear],
                                    center: .center,
                                    startRadius: 0,
                                    endRadius: 35
                                )
                            )
                            .frame(width: 70, height: 70)
                        
                        Circle()
                            .fill(Color.red.opacity(0.12))
                            .frame(width: 50, height: 50)
                        
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [Color(red: 1.0, green: 0.45, blue: 0.3), Color.red],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                    }
                    
                    // App info
                    VStack(spacing: 6) {
                        HStack(spacing: 6) {
                            if let icon = proc.icon {
                                Image(nsImage: icon)
                                    .resizable()
                                    .frame(width: 18, height: 18)
                            }
                            
                            Text("Quit \(proc.name)?")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                        }
                        
                        Text("This will terminate the application and you may lose unsaved changes.")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.white.opacity(0.5))
                            .multilineTextAlignment(.center)
                            .lineSpacing(1.5)
                            .padding(.horizontal, 8)
                    }
                    
                    // Action buttons
                    VStack(spacing: 6) {
                        HStack(spacing: 8) {
                            // Cancel
                            Button(action: {
                                withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                                    processToQuit = nil
                                }
                            }) {
                                Text("Cancel")
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundColor(.white.opacity(0.75))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 9)
                                    .background(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .fill(Color.white.opacity(0.08))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                    .strokeBorder(Color.white.opacity(0.08), lineWidth: 0.5)
                                            )
                                    )
                            }
                            .buttonStyle(.plain)
                            
                            // Quit
                            Button(action: {
                                let pidToKill = proc.pid
                                withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                                    processToQuit = nil
                                }
                                viewModel.terminateApp(pid: pidToKill, force: false)
                            }) {
                                HStack(spacing: 4) {
                                    Image(systemName: "stop.fill")
                                        .font(.system(size: 8, weight: .bold))
                                    Text("Quit")
                                        .font(.system(size: 11.5, weight: .bold))
                                }
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 9)
                                .background(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(
                                            LinearGradient(
                                                colors: [Color.orange.opacity(0.9), Color(red: 0.95, green: 0.45, blue: 0.15)],
                                                startPoint: .top,
                                                endPoint: .bottom
                                            )
                                        )
                                        .shadow(color: Color.orange.opacity(0.3), radius: 6, x: 0, y: 3)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                        
                        // Force Quit
                        Button(action: {
                            let pidToKill = proc.pid
                            withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                                processToQuit = nil
                            }
                            viewModel.terminateApp(pid: pidToKill, force: true)
                        }) {
                            HStack(spacing: 4) {
                                Image(systemName: "bolt.fill")
                                    .font(.system(size: 8, weight: .bold))
                                Text("Force Quit")
                                    .font(.system(size: 11.5, weight: .bold))
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: [Color(red: 0.9, green: 0.2, blue: 0.2), Color(red: 0.7, green: 0.1, blue: 0.1)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                                    .shadow(color: Color.red.opacity(0.35), radius: 8, x: 0, y: 4)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.top, 2)
                }
                .padding(24)
                .frame(width: 310)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.12, green: 0.11, blue: 0.16),
                                    Color(red: 0.09, green: 0.09, blue: 0.13)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .shadow(color: Color.black.opacity(0.6), radius: 30, x: 0, y: 10)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [Color.white.opacity(0.12), Color.white.opacity(0.04)],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 0.5
                        )
                )
            }
        }
        .transition(.opacity)
    }
    
    // MARK: - Helpers
    
    private func memoryColor(bytes: UInt64) -> Color {
        let mb = Double(bytes) / (1024.0 * 1024.0)
        if mb > 1000 {
            return Color(red: 1.0, green: 0.38, blue: 0.3)
        } else if mb > 500 {
            return Color(red: 1.0, green: 0.68, blue: 0.2)
        } else if mb > 200 {
            return Color(red: 0.4, green: 0.7, blue: 1.0)
        } else {
            return Color(red: 0.3, green: 0.85, blue: 0.55)
        }
    }
    
    private func memoryBarGradient(bytes: UInt64) -> [Color] {
        let mb = Double(bytes) / (1024.0 * 1024.0)
        if mb > 1000 {
            return [Color(red: 1.0, green: 0.4, blue: 0.3), Color(red: 1.0, green: 0.25, blue: 0.2)]
        } else if mb > 500 {
            return [Color(red: 1.0, green: 0.7, blue: 0.2), Color(red: 1.0, green: 0.5, blue: 0.15)]
        } else if mb > 200 {
            return [Color(red: 0.35, green: 0.55, blue: 1.0), Color(red: 0.5, green: 0.7, blue: 1.0)]
        } else {
            return [Color(red: 0.2, green: 0.8, blue: 0.5), Color(red: 0.3, green: 0.9, blue: 0.6)]
        }
    }
    
    private func memoryLabel(bytes: UInt64) -> String {
        let mb = Double(bytes) / (1024.0 * 1024.0)
        if mb > 1000 { return "HIGH" }
        else if mb > 500 { return "MODERATE" }
        else if mb > 200 { return "NORMAL" }
        else { return "LOW" }
    }
}
