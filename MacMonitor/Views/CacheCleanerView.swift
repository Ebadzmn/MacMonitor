//
//  CacheCleanerView.swift
//  MacMonitor
//

import SwiftUI

public struct CacheCleanerView: View {
    @ObservedObject var cacheCleaner: CacheCleanerService
    @State private var showingConfirmation = false
    
    public init(cacheCleaner: CacheCleanerService) {
        self.cacheCleaner = cacheCleaner
    }
    
    public var body: some View {
        ZStack {
            VStack(spacing: 12) {
                // Header
                HStack {
                    HStack(spacing: 8) {
                        ZStack {
                            Circle()
                                .fill(LinearGradient(colors: [.orange, .red], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 26, height: 26)
                            Image(systemName: "sparkles")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.white)
                        }
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Cache & Junk Cleaner")
                                .font(.system(size: 13, weight: .bold))
                            Text("Free up disk space safely")
                                .font(.system(size: 10))
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    Spacer()
                    
                    Button(action: {
                        cacheCleaner.scanCache()
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: cacheCleaner.isScanning ? "arrow.triangle.2.circlepath" : "magnifyingglass")
                                .rotationEffect(.degrees(cacheCleaner.isScanning ? 360 : 0))
                                .animation(cacheCleaner.isScanning ? Animation.linear(duration: 1).repeatForever(autoreverses: false) : .default, value: cacheCleaner.isScanning)
                            Text(cacheCleaner.isScanning ? "Scanning..." : "Rescan")
                        }
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.blue)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.blue.opacity(0.12))
                        .cornerRadius(6)
                    }
                    .buttonStyle(.plain)
                    .disabled(cacheCleaner.isScanning || cacheCleaner.isCleaning)
                }
                .padding(.horizontal, 14)
                .padding(.top, 12)
                
                Divider()
                    .opacity(0.5)
                
                // Realtime Scan Progress Bar (if Scanning)
                if cacheCleaner.isScanning {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("Scanning Cache Files...")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(.blue)
                            Spacer()
                            Text("\(Int(cacheCleaner.scanProgress * 100))%")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundColor(.blue)
                        }
                        
                        GeometryReader { geometry in
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(Color.blue.opacity(0.15))
                                    .frame(height: 6)
                                
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(
                                        LinearGradient(colors: [.blue, .cyan], startPoint: .leading, endPoint: .trailing)
                                    )
                                    .frame(width: geometry.size.width * CGFloat(cacheCleaner.scanProgress), height: 6)
                                    .animation(.easeInOut(duration: 0.2), value: cacheCleaner.scanProgress)
                            }
                        }
                        .frame(height: 6)
                    }
                    .padding(.horizontal, 14)
                }
                
                // Realtime Cleaning Progress Bar (if Cleaning)
                if cacheCleaner.isCleaning {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            HStack(spacing: 4) {
                                Image(systemName: "trash.fill")
                                    .font(.system(size: 10))
                                    .foregroundColor(.orange)
                                Text("Cleaning \(cacheCleaner.currentCleaningItem)...")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundColor(.orange)
                                    .lineLimit(1)
                            }
                            Spacer()
                            Text("\(Int(cacheCleaner.cleanProgress * 100))%")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundColor(.orange)
                        }
                        
                        GeometryReader { geometry in
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(Color.orange.opacity(0.15))
                                    .frame(height: 6)
                                
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(
                                        LinearGradient(colors: [.orange, .red], startPoint: .leading, endPoint: .trailing)
                                    )
                                    .frame(width: geometry.size.width * CGFloat(cacheCleaner.cleanProgress), height: 6)
                                    .animation(.easeInOut(duration: 0.2), value: cacheCleaner.cleanProgress)
                            }
                        }
                        .frame(height: 6)
                    }
                    .padding(.horizontal, 14)
                }
                
                // Categories List
                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(cacheCleaner.categories) { category in
                            CacheCategoryRow(
                                category: category,
                                isScanning: cacheCleaner.isScanning,
                                isCleaning: cacheCleaner.isCleaning && cacheCleaner.currentCleaningItem == category.name,
                                onToggle: {
                                    cacheCleaner.toggleCategory(id: category.id)
                                }
                            )
                        }
                    }
                    .padding(.horizontal, 14)
                }
                .frame(maxHeight: 200)
                
                // Action Bar / Summary
                VStack(spacing: 8) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Selected to clean:")
                                .font(.system(size: 10))
                                .foregroundColor(.secondary)
                            Text(cacheCleaner.formattedTotalSelectedSize)
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundColor(cacheCleaner.totalSelectedSizeBytes > 0 ? .orange : .secondary)
                        }
                        
                        Spacer()
                        
                        Button(action: {
                            withAnimation {
                                showingConfirmation = true
                            }
                        }) {
                            HStack(spacing: 6) {
                                Image(systemName: cacheCleaner.isCleaning ? "arrow.triangle.2.circlepath" : "trash.fill")
                                    .rotationEffect(.degrees(cacheCleaner.isCleaning ? 360 : 0))
                                    .animation(cacheCleaner.isCleaning ? Animation.linear(duration: 1).repeatForever(autoreverses: false) : .default, value: cacheCleaner.isCleaning)
                                Text(cacheCleaner.isCleaning ? "Cleaning..." : "Clean Selected")
                            }
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(
                                LinearGradient(
                                    colors: cacheCleaner.totalSelectedSizeBytes > 0 ? [.orange, .red] : [.gray.opacity(0.5), .gray],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .cornerRadius(8)
                            .shadow(color: cacheCleaner.totalSelectedSizeBytes > 0 ? Color.red.opacity(0.3) : Color.clear, radius: 4, y: 2)
                        }
                        .buttonStyle(.plain)
                        .disabled(cacheCleaner.totalSelectedSizeBytes == 0 || cacheCleaner.isCleaning || cacheCleaner.isScanning)
                    }
                    .padding(.horizontal, 14)
                    
                    if !cacheCleaner.statusMessage.isEmpty {
                        Text(cacheCleaner.statusMessage)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(cacheCleaner.statusMessage.contains("Cleaned") ? .green : .secondary)
                            .padding(.bottom, 6)
                    }
                }
            }
            .disabled(showingConfirmation)
            .blur(radius: showingConfirmation ? 2 : 0)
            
            // Custom Confirmation Card (Fixes macOS MenuBar Popover Alert Lock)
            if showingConfirmation {
                VStack(spacing: 12) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 28))
                        .foregroundColor(.orange)
                    
                    Text("Clean Selected Cache?")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.primary)
                    
                    Text("This will delete temporary cache files in selected categories (\(cacheCleaner.formattedTotalSelectedSize)). This process is safe and reclaims disk space.")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 8)
                    
                    HStack(spacing: 12) {
                        Button(action: {
                            withAnimation {
                                showingConfirmation = false
                            }
                        }) {
                            Text("Cancel")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(.primary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                                .background(Color.primary.opacity(0.1))
                                .cornerRadius(6)
                        }
                        .buttonStyle(.plain)
                        
                        Button(action: {
                            withAnimation {
                                showingConfirmation = false
                            }
                            cacheCleaner.cleanSelectedCache()
                        }) {
                            Text("Clean")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                                .background(Color.red)
                                .cornerRadius(6)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color(NSColor.windowBackgroundColor))
                        .shadow(color: Color.black.opacity(0.3), radius: 10, x: 0, y: 4)
                )
                .padding(.horizontal, 20)
                .transition(.scale.combined(with: .opacity))
            }
        }
        .onAppear {
            if cacheCleaner.categories.allSatisfy({ $0.sizeBytes == 0 }) {
                cacheCleaner.scanCache()
            }
        }
    }
}

struct CacheCategoryRow: View {
    let category: CacheCategory
    let isScanning: Bool
    let isCleaning: Bool
    let onToggle: () -> Void
    
    @State private var isHovered = false
    
    var body: some View {
        HStack(spacing: 10) {
            Button(action: onToggle) {
                Image(systemName: category.isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(category.isSelected ? .blue : .secondary)
            }
            .buttonStyle(.plain)
            
            ZStack {
                Circle()
                    .fill(Color.primary.opacity(0.06))
                    .frame(width: 26, height: 26)
                Image(systemName: category.iconName)
                    .font(.system(size: 11))
                    .foregroundColor(.primary.opacity(0.8))
            }
            
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(category.name)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.primary)
                    
                    if isCleaning {
                        Text("(Cleaning...)")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(.orange)
                    }
                }
                Text(category.description)
                    .font(.system(size: 9))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
            
            Spacer()
            
            if isScanning {
                ProgressView()
                    .controlSize(.small)
                    .scaleEffect(0.7)
            } else {
                Text(category.formattedSize)
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(category.sizeBytes > 0 ? .primary : .secondary.opacity(0.5))
            }
        }
        .padding(8)
        .background(Color.primary.opacity(isCleaning ? 0.12 : (isHovered ? 0.06 : 0.03)))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(isCleaning ? Color.orange.opacity(0.6) : Color.clear, lineWidth: 1)
        )
        .onHover { hovering in
            isHovered = hovering
        }
    }
}
