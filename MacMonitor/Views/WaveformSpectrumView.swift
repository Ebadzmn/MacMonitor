//
//  WaveformSpectrumView.swift
//  MacMonitor
//
//  Exact recreation of the OneMenu "System Monitoring" audio-frequency waveform bar spectrum.
//

import SwiftUI

/// High-density real-time waveform spectrum bar visualizer matching OneMenu's design.
public struct WaveformSpectrumView: View {
    let cpuUsage: Double
    let memoryUsage: Double
    let history: [Double]
    let height: CGFloat
    let barColor: Color
    let glowColor: Color
    let baselineColor: Color
    
    // Internal animation state for continuous organic wave ripple
    @State private var phase: Double = 0.0
    
    public init(
        cpuUsage: Double,
        memoryUsage: Double = 50.0,
        history: [Double] = [],
        height: CGFloat = 110,
        barColor: Color = Color(red: 0.05, green: 0.48, blue: 1.0),
        glowColor: Color = Color(red: 0.25, green: 0.75, blue: 1.0),
        baselineColor: Color = Color(red: 0.05, green: 0.35, blue: 0.85)
    ) {
        self.cpuUsage = cpuUsage
        self.memoryUsage = memoryUsage
        self.history = history
        self.height = height
        self.barColor = barColor
        self.glowColor = glowColor
        self.baselineColor = baselineColor
    }
    
    public var body: some View {
        TimelineView(.animation(minimumInterval: 0.04, paused: false)) { timeline in
            GeometryReader { geometry in
                let width = geometry.size.width
                let barWidth: CGFloat = 1.8
                let spacing: CGFloat = 1.6
                let totalSlot = barWidth + spacing
                let barCount = max(Int(width / totalSlot), 20)
                let time = timeline.date.timeIntervalSinceReferenceDate
                
                ZStack(alignment: .bottom) {
                    // Solid dark background
                    Color(red: 0.02, green: 0.02, blue: 0.04)
                    
                    // Bars container
                    HStack(alignment: .bottom, spacing: spacing) {
                        ForEach(0..<barCount, id: \.self) { index in
                            let barHeight = calculateBarHeight(
                                index: index,
                                totalCount: barCount,
                                time: time,
                                maxHeight: geometry.size.height - 18
                            )
                            
                            // Vertical Needle Bar
                            Rectangle()
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            glowColor,
                                            barColor,
                                            barColor.opacity(0.85)
                                        ],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .frame(width: barWidth, height: max(barHeight, 4.0))
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.bottom, 6)
                    
                    // Sharp Horizontal Baseline Line
                    Rectangle()
                        .fill(baselineColor)
                        .frame(height: 1.5)
                        .shadow(color: glowColor.opacity(0.5), radius: 2, y: 0)
                        .padding(.bottom, 5.5)
                }
            }
        }
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.white.opacity(0.08), lineWidth: 0.5)
        )
    }
    
    /// Computes individual bar height using harmonic wave mathematics driven by live CPU and history
    private func calculateBarHeight(index: Int, totalCount: Int, time: Double, maxHeight: CGFloat) -> CGFloat {
        let normalizedIndex = Double(index) / Double(totalCount)
        
        // Multi-frequency wave synthesis mimicking audio spectrum analyzer
        let speed = 2.2
        let wave1 = sin((normalizedIndex * 14.0) - (time * speed)) * 0.28
        let wave2 = cos((normalizedIndex * 26.0) + (time * speed * 1.3)) * 0.18
        let wave3 = sin((normalizedIndex * 42.0) - (time * speed * 0.7)) * 0.12
        let noise = sin(Double(index * 73) * 0.85) * 0.14
        
        // Base amplitude modulated by live CPU load
        let cpuFactor = min(max(cpuUsage / 100.0, 0.15), 1.0)
        let baseLevel = 0.30 + (cpuFactor * 0.45)
        
        // Center-weighted distribution (higher in middle, tapering at edges like OneMenu screenshot)
        let bellCurve = sin(normalizedIndex * .pi)
        let edgeTaper = pow(bellCurve, 0.4) // gentle edge falloff
        
        let rawHeight = (baseLevel + wave1 + wave2 + wave3 + noise) * edgeTaper
        let clampedHeight = min(max(rawHeight, 0.06), 0.98)
        
        return CGFloat(clampedHeight) * maxHeight
    }
}
