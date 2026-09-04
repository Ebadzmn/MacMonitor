//
//  SystemWaveformGraphView.swift
//  MacMonitor
//
//  Exact recreation of the OneMenu real-time audio-spectrum / waveform needle bar graph.
//

import SwiftUI

/// Ultra-dense, aesthetic audio-waveform needle bar graph matching OneMenu's design.
public struct SystemWaveformGraphView: View {
    let history: [Double]
    let currentUsage: Double
    let tintColor: Color
    let glowColor: Color
    let height: CGFloat
    
    public init(
        history: [Double],
        currentUsage: Double,
        tintColor: Color = Color(red: 0.05, green: 0.50, blue: 1.0),
        glowColor: Color = Color(red: 0.30, green: 0.75, blue: 1.0),
        height: CGFloat = 52
    ) {
        self.history = history
        self.currentUsage = currentUsage
        self.tintColor = tintColor
        self.glowColor = glowColor
        self.height = height
    }
    
    public var body: some View {
        GeometryReader { geometry in
            let totalWidth = geometry.size.width
            let barWidth: CGFloat = 2.0
            let spacing: CGFloat = 2.0
            let slot = barWidth + spacing
            let barCount = max(Int(totalWidth / slot), 20)
            let values = generateBarValues(count: barCount)
            let maxHeight = geometry.size.height - 12.0
            
            ZStack(alignment: .bottom) {
                // Pitch black background
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color(red: 0.02, green: 0.03, blue: 0.05))
                
                // Vertical Needle Bars
                HStack(alignment: .bottom, spacing: spacing) {
                    ForEach(0..<barCount, id: \.self) { i in
                        let val = values[i]
                        let clamped = min(max(val, 0.0), 100.0)
                        let barH = max(CGFloat(clamped / 100.0) * maxHeight, 3.0)
                        
                        Rectangle()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        glowColor,
                                        tintColor,
                                        tintColor.opacity(0.75)
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(width: barWidth, height: barH)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.bottom, 6)
                
                // Solid Horizontal Baseline Line
                Rectangle()
                    .fill(tintColor.opacity(0.85))
                    .frame(height: 1.5)
                    .padding(.bottom, 5.5)
            }
        }
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(Color.white.opacity(0.08), lineWidth: 0.5)
        )
        .animation(.easeInOut(duration: 0.3), value: currentUsage)
    }
    
    /// Generates needle bar heights reflecting telemetry history with waveform peaks
    private func generateBarValues(count: Int) -> [Double] {
        guard !history.isEmpty else {
            return Array(repeating: currentUsage, count: count)
        }
        
        var result = [Double](repeating: 0.0, count: count)
        let histCount = history.count
        
        for i in 0..<count {
            let progress = Double(i) / Double(count - 1)
            let histIdx = progress * Double(histCount - 1)
            let low = Int(floor(histIdx))
            let high = min(low + 1, histCount - 1)
            let frac = histIdx - Double(low)
            
            let val = history[low] + (history[high] - history[low]) * frac
            
            // Subtle rhythmic harmonics mimicking OneMenu audio waveform
            let harmonic1 = sin(Double(i) * 0.75) * 0.16
            let harmonic2 = cos(Double(i) * 1.45) * 0.10
            let jitter = sin(Double(i * 37)) * 0.08
            
            let multiplier = max(0.2, 1.0 + harmonic1 + harmonic2 + jitter)
            let finalVal = max(6.0, val * multiplier)
            result[i] = min(finalVal, 100.0)
        }
        
        return result
    }
}
