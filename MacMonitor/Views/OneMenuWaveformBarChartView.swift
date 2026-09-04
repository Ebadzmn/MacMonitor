//
//  OneMenuWaveformBarChartView.swift
//  MacMonitor
//
//  Ultra-dense, rhythmic vertical audio-waveform bar visualizer inspired by OneMenu.
//

import SwiftUI

/// Ultra-dense, aesthetic audio-waveform style real-time bar spectrum with dynamic vertical height fluctuation and neon glow.
public struct OneMenuWaveformBarChartView: View {
    let history: [Double]
    let baseColor: Color
    let glowColor: Color
    let height: CGFloat
    let barCount: Int
    
    public init(
        history: [Double],
        baseColor: Color = Color(red: 0.05, green: 0.45, blue: 0.95),
        glowColor: Color = Color(red: 0.20, green: 0.70, blue: 1.0),
        height: CGFloat = 46,
        barCount: Int = 45
    ) {
        self.history = history
        self.baseColor = baseColor
        self.glowColor = glowColor
        self.height = height
        self.barCount = barCount
    }
    
    public var body: some View {
        GeometryReader { geometry in
            let availableWidth = geometry.size.width
            let spacing: CGFloat = 1.8
            let totalSpacing = CGFloat(barCount - 1) * spacing
            let barWidth = max((availableWidth - totalSpacing) / CGFloat(barCount), 1.5)
            let interpolated = generateDenseWaveformData(from: history, targetCount: barCount)
            
            HStack(alignment: .bottom, spacing: spacing) {
                ForEach(0..<barCount, id: \.self) { idx in
                    let val = interpolated[idx]
                    let clamped = min(max(val, 0.0), 100.0)
                    let minH: CGFloat = 3.0
                    let barH = max(minH, CGFloat(clamped / 100.0) * (geometry.size.height - 4.0))
                    let isPeak = (clamped > 60.0)
                    let isRightEdge = (idx >= barCount - 3)
                    
                    VStack(spacing: 0) {
                        Spacer(minLength: 0)
                        
                        RoundedRectangle(cornerRadius: barWidth / 2.0, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: isPeak ? [
                                        glowColor,
                                        baseColor.opacity(0.85),
                                        baseColor.opacity(0.40)
                                    ] : [
                                        glowColor.opacity(isRightEdge ? 0.95 : 0.75),
                                        baseColor.opacity(0.70),
                                        baseColor.opacity(0.35)
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(width: barWidth, height: barH)
                            .shadow(color: isRightEdge ? glowColor.opacity(0.6) : (isPeak ? glowColor.opacity(0.35) : .clear), radius: 2.5, x: 0, y: 0)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        }
        .frame(height: height)
        .padding(.horizontal, 6)
        .padding(.vertical, 4)
        .background(
            ZStack {
                // Pitch black background matching OneMenu
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color(red: 0.03, green: 0.04, blue: 0.06).opacity(0.95))
                
                // Subtle bottom floor baseline glow
                VStack {
                    Spacer()
                    Rectangle()
                        .fill(
                            LinearGradient(
                                colors: [Color.clear, glowColor.opacity(0.25), glowColor.opacity(0.50)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(height: 1.2)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.06), lineWidth: 0.5)
            )
        )
        .animation(.spring(response: 0.28, dampingFraction: 0.8), value: history)
    }
    
    /// Generates high-density interpolated bars with organic rhythmic waveform jitter like OneMenu
    private func generateDenseWaveformData(from source: [Double], targetCount: Int) -> [Double] {
        guard !source.isEmpty else { return Array(repeating: 15.0, count: targetCount) }
        
        var result = [Double](repeating: 0.0, count: targetCount)
        let sourceCount = source.count
        
        for i in 0..<targetCount {
            let progress = Double(i) / Double(targetCount - 1)
            let sourceIndex = progress * Double(sourceCount - 1)
            let lowIndex = Int(floor(sourceIndex))
            let highIndex = min(lowIndex + 1, sourceCount - 1)
            let fraction = sourceIndex - Double(lowIndex)
            
            let v1 = source[lowIndex]
            let v2 = source[highIndex]
            let interpolated = v1 + (v2 - v1) * fraction
            
            // Micro-waveform modulation (mimicking audio visualizer jitter from the screenshot)
            let waveFactor1 = sin(Double(i) * 0.95) * 0.18
            let waveFactor2 = cos(Double(i) * 1.6) * 0.12
            let modulation = 1.0 + waveFactor1 + waveFactor2
            
            let finalVal = max(8.0, interpolated * modulation)
            result[i] = min(finalVal, 100.0)
        }
        
        return result
    }
}
