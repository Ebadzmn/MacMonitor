//
//  RealtimeBarChartView.swift
//  MacMonitor
//
//  A state-of-the-art visual equalizer bar chart for real-time telemetry history.
//

import SwiftUI

/// Modern real-time bar spectrum / histogram visualizer with animated peaks, dynamic glow, and gradient levels.
public struct RealtimeBarChartView: View {
    let history: [Double]
    let barColorPreset: BarColorPreset
    let height: CGFloat
    let showPeakDots: Bool
    
    public enum BarColorPreset {
        case dynamicCpu
        case dynamicMemory
        case dynamicNetwork
        case custom([Color])
        
        func colors(for value: Double) -> [Color] {
            switch self {
            case .dynamicCpu:
                if value > 85 {
                    return [Color(red: 1.0, green: 0.25, blue: 0.25), Color(red: 1.0, green: 0.45, blue: 0.35)]
                } else if value > 50 {
                    return [Color(red: 1.0, green: 0.65, blue: 0.2), Color(red: 1.0, green: 0.8, blue: 0.3)]
                } else {
                    return [Color(red: 0.2, green: 0.6, blue: 1.0), Color(red: 0.2, green: 0.9, blue: 0.9)]
                }
                
            case .dynamicMemory:
                if value > 85 {
                    return [Color(red: 1.0, green: 0.3, blue: 0.3), Color(red: 1.0, green: 0.5, blue: 0.3)]
                } else if value > 70 {
                    return [Color(red: 1.0, green: 0.7, blue: 0.2), Color(red: 1.0, green: 0.85, blue: 0.3)]
                } else {
                    return [Color(red: 0.2, green: 0.8, blue: 0.5), Color(red: 0.1, green: 0.9, blue: 0.7)]
                }
                
            case .dynamicNetwork:
                return [Color(red: 0.2, green: 0.8, blue: 0.5), Color(red: 0.2, green: 0.6, blue: 1.0)]
                
            case .custom(let colors):
                return colors
            }
        }
    }
    
    public init(
        history: [Double],
        barColorPreset: BarColorPreset = .dynamicCpu,
        height: CGFloat = 36,
        showPeakDots: Bool = true
    ) {
        self.history = history
        self.barColorPreset = barColorPreset
        self.height = height
        self.showPeakDots = showPeakDots
    }
    
    public var body: some View {
        GeometryReader { geometry in
            let availableWidth = geometry.size.width
            let count = max(history.count, 1)
            let spacing: CGFloat = 2.5
            let totalSpacing = CGFloat(count - 1) * spacing
            let barWidth = max((availableWidth - totalSpacing) / CGFloat(count), 2.0)
            
            HStack(alignment: .bottom, spacing: spacing) {
                ForEach(Array(history.enumerated()), id: \.offset) { index, val in
                    let clamped = min(max(val, 0.0), 100.0)
                    let normalizedHeight = max(CGFloat(clamped / 100.0) * geometry.size.height, 2.5)
                    let colors = barColorPreset.colors(for: clamped)
                    let isLatest = (index == history.count - 1)
                    
                    VStack(spacing: 1.5) {
                        if showPeakDots && clamped > 5 {
                            // Peak glow dot
                            Circle()
                                .fill(colors.last ?? .cyan)
                                .frame(width: max(barWidth * 0.85, 2.0), height: max(barWidth * 0.85, 2.0))
                                .shadow(color: isLatest ? (colors.last?.opacity(0.8) ?? .clear) : .clear, radius: 3)
                        }
                        
                        // Vertical bar capsule
                        RoundedRectangle(cornerRadius: barWidth / 2.0, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: colors,
                                    startPoint: .bottom,
                                    endPoint: .top
                                )
                            )
                            .frame(width: barWidth, height: normalizedHeight)
                            .overlay(
                                RoundedRectangle(cornerRadius: barWidth / 2.0, style: .continuous)
                                    .stroke(Color.white.opacity(isLatest ? 0.4 : 0.08), lineWidth: 0.5)
                            )
                            .shadow(color: isLatest ? colors.first?.opacity(0.4) ?? .clear : .clear, radius: 2)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        }
        .frame(height: height)
        .padding(.horizontal, 4)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.black.opacity(0.25))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.05), lineWidth: 0.5)
                )
        )
        .animation(.spring(response: 0.35, dampingFraction: 0.75), value: history)
    }
}
