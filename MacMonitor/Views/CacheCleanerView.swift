//
//  CacheCleanerView.swift
//  MacMonitor
//

import SwiftUI

public struct CacheCleanerView: View {
    @ObservedObject var cacheCleaner: CacheCleanerService
    public var onClose: (() -> Void)? = nil
    @State private var showingConfirmation = false
    
    public init(cacheCleaner: CacheCleanerService, onClose: (() -> Void)? = nil) {
        self.cacheCleaner = cacheCleaner
        self.onClose = onClose
    }
    
    public var body: some View {
        ZStack {
            VStack(spacing: 0) {
                headerSection
                
                statusHeroBanner
                    .padding(.horizontal, 14)
                    .padding(.top, 8)
                    .padding(.bottom, 6)
                
                if let warning = cacheCleaner.runningAppWarning {
                    HStack(spacing: 6) {
                        Image(systemName: "info.circle.fill")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(.orange)
                        Text(warning)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.white.opacity(0.85))
                            .lineLimit(2)
                        Spacer()
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(Color.orange.opacity(0.12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .strokeBorder(Color.orange.opacity(0.25), lineWidth: 0.5)
                            )
                    )
                    .padding(.horizontal, 14)
                    .padding(.bottom, 4)
                }
                
                categoriesHeaderBar
                    .padding(.horizontal, 14)
                    .padding(.vertical, 4)
                
                // Categories List (Takes all remaining flexible height)
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 8) {
                        ForEach(cacheCleaner.categories) { category in
                            CacheCategoryCard(
                                category: category,
                                isScanningThis: cacheCleaner.isScanning && cacheCleaner.currentScanningCategory == category.name,
                                isCleaningThis: cacheCleaner.isCleaning && cacheCleaner.currentCleaningItem == category.name,
                                isCleanedSuccess: cacheCleaner.hasCleanedSuccess,
                                onToggle: {
                                    cacheCleaner.toggleCategory(id: category.id)
                                }
                            )
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.top, 4)
                    .padding(.bottom, 12)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                
                // Pinned Bottom Action Dock
                bottomActionDock
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .disabled(showingConfirmation)
            .blur(radius: showingConfirmation ? 2 : 0)
            
            // Custom Confirmation Modal Overlay
            if showingConfirmation {
                confirmationOverlay
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(backgroundGradient)
        .onAppear {
            if !cacheCleaner.hasScanned && !cacheCleaner.isScanning && !cacheCleaner.isCleaning {
                // Allow the 0.2s screen slide transition to finish before initiating active scan
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    if !cacheCleaner.hasScanned && !cacheCleaner.isScanning && !cacheCleaner.isCleaning {
                        cacheCleaner.scanCache()
                    }
                }
            }
        }
    }
    
    // MARK: - Background
    
    private var backgroundGradient: some View {
        ZStack {
            Color(red: 0.07, green: 0.07, blue: 0.10)
            
            RadialGradient(
                colors: [Color.orange.opacity(0.08), Color.clear],
                center: .topLeading,
                startRadius: 0,
                endRadius: 280
            )
            
            RadialGradient(
                colors: [Color.red.opacity(0.05), Color.clear],
                center: .bottomTrailing,
                startRadius: 0,
                endRadius: 280
            )
        }
    }
    
    // MARK: - Header
    
    private var headerSection: some View {
        HStack(alignment: .center) {
            HStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 1.0, green: 0.5, blue: 0.2), Color(red: 0.9, green: 0.2, blue: 0.3)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 28, height: 28)
                        .shadow(color: Color.orange.opacity(0.3), radius: 4, y: 1)
                    
                    Image(systemName: "sparkles")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white)
                }
                
                VStack(alignment: .leading, spacing: 1) {
                    Text("Cache & Junk Cleaner")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    Text("Reclaim safe disk space")
                        .font(.system(size: 9))
                        .foregroundColor(.white.opacity(0.45))
                }
            }
            
            Spacer()
            
            HStack(spacing: 6) {
                Button(action: {
                    cacheCleaner.scanCache()
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: cacheCleaner.isScanning ? "arrow.triangle.2.circlepath" : "arrow.clockwise")
                            .font(.system(size: 10, weight: .semibold))
                            .rotationEffect(.degrees(cacheCleaner.isScanning ? 360 : 0))
                            .animation(cacheCleaner.isScanning ? Animation.linear(duration: 1).repeatForever(autoreverses: false) : .default, value: cacheCleaner.isScanning)
                        
                        Text(cacheCleaner.isScanning ? "Scanning..." : "Rescan")
                            .font(.system(size: 10, weight: .semibold))
                    }
                    .foregroundColor(cacheCleaner.isScanning ? .cyan : .orange)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill((cacheCleaner.isScanning ? Color.cyan : Color.orange).opacity(0.12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .strokeBorder((cacheCleaner.isScanning ? Color.cyan : Color.orange).opacity(0.25), lineWidth: 0.5)
                            )
                    )
                }
                .buttonStyle(.plain)
                .disabled(cacheCleaner.isScanning || cacheCleaner.isCleaning)
                
                if let onClose = onClose {
                    Button(action: { onClose() }) {
                        Image(systemName: "xmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.white.opacity(0.5))
                            .frame(width: 24, height: 24)
                            .background(
                                Circle()
                                    .fill(Color.white.opacity(0.08))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color.white.opacity(0.03))
        .overlay(alignment: .bottom) {
            Divider().background(Color.white.opacity(0.08))
        }
    }
    
    // MARK: - Live Hero Status Banner
    
    private var statusHeroBanner: some View {
        Group {
            if cacheCleaner.isCleaning {
                // ACTIVE CLEANING STATE (REAL-TIME LIVE FEEDBACK)
                VStack(spacing: 8) {
                    HStack(spacing: 10) {
                        ZStack {
                            Circle()
                                .fill(Color.orange.opacity(0.2))
                                .frame(width: 34, height: 34)
                            
                            Image(systemName: "trash.fill")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.orange)
                        }
                        
                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                Text("Cleaning in Progress...")
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundColor(.white)
                                
                                Spacer()
                                
                                Text("\(Int(cacheCleaner.cleanProgress * 100))%")
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                    .foregroundColor(.orange)
                            }
                            
                            HStack(spacing: 4) {
                                Text("Freed: \(cacheCleaner.formattedLiveFreedSize)")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundColor(.orange.opacity(0.9))
                                
                                Text("•")
                                    .font(.system(size: 8))
                                    .foregroundColor(.white.opacity(0.3))
                                
                                Text("\(cacheCleaner.totalFilesCleaned) files deleted")
                                    .font(.system(size: 10))
                                    .foregroundColor(.white.opacity(0.6))
                            }
                        }
                    }
                    
                    // Cleaning Progress Bar
                    GeometryReader { geometry in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.white.opacity(0.08))
                                .frame(height: 5)
                            
                            Capsule()
                                .fill(
                                    LinearGradient(colors: [.orange, .red], startPoint: .leading, endPoint: .trailing)
                                )
                                .frame(width: max(8, geometry.size.width * CGFloat(cacheCleaner.cleanProgress)), height: 5)
                                .animation(.easeOut(duration: 0.2), value: cacheCleaner.cleanProgress)
                        }
                    }
                    .frame(height: 5)
                }
                .padding(10)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color.orange.opacity(0.09))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(Color.orange.opacity(0.3), lineWidth: 0.8)
                        )
                )
            } else if cacheCleaner.hasCleanedSuccess {
                // CLEAN SUCCESS STATE (CELEBRATORY GREEN HERO CARD)
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [Color.green.opacity(0.3), Color.teal.opacity(0.2)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 40, height: 40)
                        
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(Color(red: 0.2, green: 0.9, blue: 0.5))
                    }
                    
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text("Clean Successful! 🎉")
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                            
                            Text("•")
                                .foregroundColor(.white.opacity(0.3))
                                .font(.system(size: 9))
                            
                            Text("Optimized")
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundColor(.green.opacity(0.8))
                        }
                        
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text("\(cacheCleaner.formattedLastCleanedSize) Reclaimed")
                                .font(.system(size: 14, weight: .heavy, design: .rounded))
                                .foregroundColor(Color(red: 0.2, green: 0.9, blue: 0.5))
                            
                            Text("(\(cacheCleaner.totalFilesCleaned) files removed)")
                                .font(.system(size: 10))
                                .foregroundColor(.white.opacity(0.55))
                        }
                    }
                    
                    Spacer()
                    
                    Button(action: {
                        cacheCleaner.scanCache()
                    }) {
                        Text("Rescan")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .fill(Color.green.opacity(0.25))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                                            .strokeBorder(Color.green.opacity(0.4), lineWidth: 0.6)
                                    )
                            )
                    }
                    .buttonStyle(.plain)
                }
                .padding(10)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color(red: 0.05, green: 0.16, blue: 0.10).opacity(0.85))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(Color.green.opacity(0.35), lineWidth: 0.8)
                        )
                )
            } else if cacheCleaner.isScanning {
                // ACTIVE SCANNING STATE (REAL-TIME LIVE COLLECTING)
                VStack(spacing: 8) {
                    HStack(alignment: .center, spacing: 10) {
                        ZStack {
                            Circle()
                                .fill(Color.cyan.opacity(0.15))
                                .frame(width: 34, height: 34)
                            
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.cyan)
                        }
                        
                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                Text("Scanning System...")
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundColor(.white)
                                
                                Spacer()
                                
                                Text("\(Int(cacheCleaner.scanProgress * 100))%")
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                    .foregroundColor(.cyan)
                            }
                            
                            HStack(spacing: 4) {
                                Text(cacheCleaner.currentScanningCategory.isEmpty ? "Analyzing directories..." : "\(cacheCleaner.currentScanningCategory)")
                                    .font(.system(size: 10, weight: .medium))
                                    .foregroundColor(.cyan.opacity(0.9))
                                
                                Text("•")
                                    .font(.system(size: 8))
                                    .foregroundColor(.white.opacity(0.3))
                                
                                Text("\(cacheCleaner.totalFilesScanned) files checked")
                                    .font(.system(size: 10))
                                    .foregroundColor(.white.opacity(0.6))
                            }
                        }
                    }
                    
                    // Scanning Progress Bar
                    GeometryReader { geometry in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.white.opacity(0.08))
                                .frame(height: 5)
                            
                            Capsule()
                                .fill(
                                    LinearGradient(colors: [.cyan, .blue], startPoint: .leading, endPoint: .trailing)
                                )
                                .frame(width: max(8, geometry.size.width * CGFloat(cacheCleaner.scanProgress)), height: 5)
                                .animation(.easeOut(duration: 0.2), value: cacheCleaner.scanProgress)
                        }
                    }
                    .frame(height: 5)
                }
                .padding(10)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color.cyan.opacity(0.08))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(Color.cyan.opacity(0.25), lineWidth: 0.8)
                        )
                )
            } else if cacheCleaner.hasScanned {
                // SCAN COMPLETE STATE
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: cacheCleaner.totalFoundSizeBytes > 0 ? [Color.orange.opacity(0.25), Color.red.opacity(0.15)] : [Color.green.opacity(0.25), Color.teal.opacity(0.15)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 38, height: 38)
                        
                        Image(systemName: cacheCleaner.totalFoundSizeBytes > 0 ? "checkmark.seal.fill" : "sparkles")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(cacheCleaner.totalFoundSizeBytes > 0 ? .orange : .green)
                    }
                    
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text("Scan Completed")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                            
                            Text("•")
                                .foregroundColor(.white.opacity(0.3))
                                .font(.system(size: 9))
                            
                            Text("\(cacheCleaner.selectedCount)/\(cacheCleaner.categories.count) Selected")
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundColor(.white.opacity(0.5))
                        }
                        
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text(cacheCleaner.formattedTotalFoundSize)
                                .font(.system(size: 15, weight: .heavy, design: .rounded))
                                .foregroundColor(cacheCleaner.totalFoundSizeBytes > 0 ? Color(red: 1.0, green: 0.6, blue: 0.2) : .green)
                            
                            Text(cacheCleaner.totalFoundSizeBytes > 0 ? "cleanable junk detected" : "system clean!")
                                .font(.system(size: 10))
                                .foregroundColor(.white.opacity(0.5))
                        }
                    }
                    
                    Spacer()
                }
                .padding(10)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color.white.opacity(0.04))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.07), lineWidth: 0.8)
                        )
                )
            }
        }
    }
    
    // MARK: - Categories Header Bar
    
    private var categoriesHeaderBar: some View {
        HStack {
            Text("JUNK CATEGORIES (\(cacheCleaner.categories.count))")
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.4))
                .tracking(0.6)
            
            Spacer()
            
            HStack(spacing: 8) {
                Button(action: {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        cacheCleaner.selectAll()
                    }
                }) {
                    Text("Select All")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundColor(.blue.opacity(0.9))
                }
                .buttonStyle(.plain)
                
                Text("•")
                    .font(.system(size: 8))
                    .foregroundColor(.white.opacity(0.2))
                
                Button(action: {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        cacheCleaner.deselectAll()
                    }
                }) {
                    Text("Deselect All")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundColor(.white.opacity(0.4))
                }
                .buttonStyle(.plain)
            }
        }
    }
    
    // MARK: - Bottom Action Dock
    
    private var bottomActionDock: some View {
        VStack(spacing: 8) {
            Divider()
                .background(Color.white.opacity(0.08))
            
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("SELECTED TO CLEAN")
                        .font(.system(size: 9, weight: .bold, design: .rounded))
                        .foregroundColor(.white.opacity(0.4))
                        .tracking(0.5)
                    
                    Text(cacheCleaner.formattedTotalSelectedSize)
                        .font(.system(size: 16, weight: .heavy, design: .rounded))
                        .foregroundColor(cacheCleaner.totalSelectedSizeBytes > 0 ? Color(red: 1.0, green: 0.5, blue: 0.2) : .white.opacity(0.35))
                }
                
                Spacer()
                
                Button(action: {
                    withAnimation {
                        showingConfirmation = true
                    }
                }) {
                    HStack(spacing: 6) {
                        Image(systemName: cacheCleaner.isCleaning ? "arrow.triangle.2.circlepath" : "trash.fill")
                            .font(.system(size: 11, weight: .bold))
                            .rotationEffect(.degrees(cacheCleaner.isCleaning ? 360 : 0))
                            .animation(cacheCleaner.isCleaning ? Animation.linear(duration: 1).repeatForever(autoreverses: false) : .default, value: cacheCleaner.isCleaning)
                        
                        Text(cacheCleaner.isCleaning ? "Cleaning..." : "Clean Selected")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(
                        LinearGradient(
                            colors: cacheCleaner.totalSelectedSizeBytes > 0 ? [Color(red: 1.0, green: 0.45, blue: 0.2), Color(red: 0.9, green: 0.2, blue: 0.3)] : [Color.white.opacity(0.12), Color.white.opacity(0.08)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .cornerRadius(8)
                    .shadow(color: cacheCleaner.totalSelectedSizeBytes > 0 ? Color.orange.opacity(0.35) : Color.clear, radius: 6, y: 2)
                }
                .buttonStyle(.plain)
                .disabled(cacheCleaner.totalSelectedSizeBytes == 0 || cacheCleaner.isCleaning || cacheCleaner.isScanning)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 10)
        }
        .background(
            Color(red: 0.08, green: 0.08, blue: 0.12)
                .opacity(0.95)
        )
    }
    
    // MARK: - Confirmation Overlay
    
    private var confirmationOverlay: some View {
        ZStack {
            Color.black.opacity(0.6)
                .ignoresSafeArea()
                .onTapGesture {
                    withAnimation { showingConfirmation = false }
                }
            
            VStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color.orange.opacity(0.15))
                        .frame(width: 44, height: 44)
                    
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(.orange)
                }
                
                Text("Clean Selected Cache?")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                Text("This will safely remove \(cacheCleaner.formattedTotalSelectedSize) of temporary files and caches to reclaim disk space.")
                    .font(.system(size: 10))
                    .foregroundColor(.white.opacity(0.65))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 10)
                
                HStack(spacing: 10) {
                    Button(action: {
                        withAnimation {
                            showingConfirmation = false
                        }
                    }) {
                        Text("Cancel")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.white.opacity(0.8))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 7)
                            .background(Color.white.opacity(0.08))
                            .cornerRadius(6)
                    }
                    .buttonStyle(.plain)
                    
                    Button(action: {
                        withAnimation {
                            showingConfirmation = false
                        }
                        cacheCleaner.cleanSelectedCache()
                    }) {
                        Text("Clean Now")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 7)
                            .background(
                                LinearGradient(colors: [.orange, .red], startPoint: .leading, endPoint: .trailing)
                            )
                            .cornerRadius(6)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 4)
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color(red: 0.12, green: 0.12, blue: 0.16))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.1), lineWidth: 0.5)
                    )
                    .shadow(color: Color.black.opacity(0.5), radius: 16, y: 6)
            )
            .padding(.horizontal, 24)
        }
    }
}

// MARK: - Category Card

struct CacheCategoryCard: View {
    let category: CacheCategory
    let isScanningThis: Bool
    let isCleaningThis: Bool
    var isCleanedSuccess: Bool = false
    let onToggle: () -> Void
    
    @State private var isHovered = false
    
    private var cardFillColor: Color {
        if isCleaningThis {
            return Color.orange.opacity(0.12)
        } else if isHovered {
            return Color.white.opacity(0.06)
        } else {
            return Color.white.opacity(0.03)
        }
    }
    
    private var cardBorderColor: Color {
        if isCleaningThis {
            return Color.orange.opacity(0.5)
        } else if isScanningThis {
            return Color.cyan.opacity(0.4)
        } else {
            return Color.white.opacity(0.05)
        }
    }
    
    private var metricTextColor: Color {
        if category.sizeBytes > 0 {
            return category.isSelected ? Color.white : Color.white.opacity(0.5)
        } else {
            return Color.white.opacity(0.25)
        }
    }
    
    var body: some View {
        HStack(spacing: 10) {
            // Checkbox
            Button(action: onToggle) {
                ZStack {
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(category.isSelected ? Color.blue : Color.white.opacity(0.08))
                        .frame(width: 18, height: 18)
                        .overlay(
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .strokeBorder(category.isSelected ? Color.blue : Color.white.opacity(0.18), lineWidth: 0.8)
                        )
                    
                    if category.isSelected {
                        Image(systemName: "checkmark")
                            .font(.system(size: 10, weight: .heavy))
                            .foregroundColor(.white)
                    }
                }
            }
            .buttonStyle(.plain)
            
            // Icon Badge
            ZStack {
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(iconColor.opacity(0.15))
                    .frame(width: 28, height: 28)
                
                Image(systemName: category.iconName)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(iconColor)
            }
            
            // Details
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(category.name)
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundColor(.white)
                    
                    if isCleaningThis {
                        Text("(Cleaning...)")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(.orange)
                    } else if isScanningThis {
                        Text("(Scanning...)")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(.cyan)
                    }
                }
                
                Text(category.description)
                    .font(.system(size: 9))
                    .foregroundColor(.white.opacity(0.45))
                    .lineLimit(1)
            }
            
            Spacer()
            
            // Right Metric / Spinner
            if isScanningThis {
                HStack(spacing: 4) {
                    Text(category.formattedSize)
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundColor(.cyan)
                    
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(.cyan)
                        .rotationEffect(.degrees(isScanningThis ? 360 : 0))
                        .animation(.linear(duration: 1.0).repeatForever(autoreverses: false), value: isScanningThis)
                }
            } else if category.sizeBytes == 0 && isCleanedSuccess {
                HStack(spacing: 3) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 9, weight: .heavy))
                    Text("Cleaned")
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                }
                .foregroundColor(Color(red: 0.2, green: 0.9, blue: 0.5))
            } else {
                Text(category.sizeBytes > 0 ? category.formattedSize : "0 B")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(metricTextColor)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(cardFillColor)
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(cardBorderColor, lineWidth: 0.6)
                )
        )
        .contentShape(Rectangle())
        .onTapGesture {
            onToggle()
        }
        .onHover { hovering in
            isHovered = hovering
        }
    }
    
    private var iconColor: Color {
        switch category.id {
        case "user_caches": return .orange
        case "system_logs": return .blue
        case "xcode_deriveddata": return .purple
        case "xcode_device_support": return Color(red: 0.6, green: 0.4, blue: 1.0)
        case "simulator_cache": return .indigo
        case "claude_vm_bundles": return Color(red: 0.9, green: 0.4, blue: 0.2)
        case "android_studio_caches": return Color(red: 0.2, green: 0.8, blue: 0.4)
        case "browser_cache": return .cyan
        case "package_caches": return .green
        case "thumbnail_cache": return .pink
        default: return .orange
        }
    }
}
