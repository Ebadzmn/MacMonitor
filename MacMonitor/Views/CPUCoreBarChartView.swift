//
//  CPUCoreBarChartView.swift
//  MacMonitor
//
//  A dedicated multi-core live activity bar chart for Apple Silicon & Intel processors.
//

import SwiftUI

/// Displays live per-core load with segmented dynamic columns and core number labels.
public struct CPUCoreBarChartView: View {
    let perCoreUsage: [Double]
    
    public init(perCoreUsage: [Double]) {
        self.perCoreUsage = perCoreUsage
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text("CORE BREAKDOWN")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundColor(.white.opacity(0.40))
                    .tracking(0.6)
                
                Spacer()
                
                Text("\(perCoreUsage.count) Cores Active")
                    .font(.system(size: 8, weight: .semibold, design: .monospaced))
                    .foregroundColor(.cyan.opacity(0.8))
            }
            
            HStack(alignment: .bottom, spacing: 3.5) {
                ForEach(Array(perCoreUsage.enumerated()), id: \.offset) { index, usage in
                    let clamped = min(max(usage, 0.0), 100.0)
                    let colors = coreColors(for: clamped)
                    
                    VStack(spacing: 3) {
                        // Level bar track & fill
                        GeometryReader { geo in
                            ZStack(alignment: .bottom) {
                                // Background track
                                RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                                    .fill(Color.white.opacity(0.06))
                                
                                // Active Fill Bar
                                RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: colors,
                                            startPoint: .bottom,
                                            endPoint: .top
                                        )
                                    )
                                    .frame(height: max(geo.size.height * CGFloat(clamped / 100.0), 2.0))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                                            .stroke(Color.white.opacity(0.15), lineWidth: 0.5)
                                    )
                                    .shadow(color: colors.first?.opacity(0.35) ?? .clear, radius: 2)
                            }
                        }
                        .frame(height: 38)
                        
                        // Core number index
                        Text("\(index + 1)")
                            .font(.system(size: 7.5, weight: .bold, design: .monospaced))
                            .foregroundColor(.white.opacity(0.45))
                    }
                }
            }
            .padding(6)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color.black.opacity(0.20))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.05), lineWidth: 0.5)
                    )
            )
            .animation(.easeInOut(duration: 0.3), value: perCoreUsage)
        }
    }
    
    private func coreColors(for value: Double) -> [Color] {
        if value > 85 {
            return [Color(red: 1.0, green: 0.3, blue: 0.25), Color(red: 1.0, green: 0.5, blue: 0.3)]
        } else if value > 50 {
            return [Color(red: 1.0, green: 0.7, blue: 0.2), Color(red: 1.0, green: 0.85, blue: 0.3)]
        } else {
            return [Color(red: 0.2, green: 0.6, blue: 1.0), Color(red: 0.2, green: 0.9, blue: 0.9)]
        }
    }
}
