//
//  HistogramBarStripView.swift
//  MacMonitor
//

import SwiftUI

/// A discrete vertical bar strip histogram graph matching native professional macOS utility styling.
/// Renders a sequence of fine vertical bars where the height corresponds to historical load/usage.
public struct HistogramBarStripView: View {
    let history: [Double]
    var barColor: Color = Color(red: 0.0, green: 0.48, blue: 1.0)
    var barWidth: CGFloat = 2.0
    var barSpacing: CGFloat = 1.5
    var height: CGFloat = 18.0
    var baselineColor: Color = Color.white.opacity(0.12)
    
    public init(
        history: [Double],
        barColor: Color = Color(red: 0.0, green: 0.48, blue: 1.0),
        barWidth: CGFloat = 2.0,
        barSpacing: CGFloat = 1.5,
        height: CGFloat = 18.0,
        baselineColor: Color = Color.white.opacity(0.12)
    ) {
        self.history = history
        self.barColor = barColor
        self.barWidth = barWidth
        self.barSpacing = barSpacing
        self.height = height
        self.baselineColor = baselineColor
    }
    
    public var body: some View {
        GeometryReader { geometry in
            let totalAvailableWidth = geometry.size.width
            let step = barWidth + barSpacing
            let maxBarsFit = max(1, Int(totalAvailableWidth / step))
            
            // Take the most recent data points that fit the width
            let visibleSlice: [Double] = {
                if history.count > maxBarsFit {
                    return Array(history.suffix(maxBarsFit))
                } else {
                    let paddingCount = maxBarsFit - history.count
                    return Array(repeating: 0.0, count: paddingCount) + history
                }
            }()
            
            ZStack(alignment: .bottomLeading) {
                // Subtle baseline horizontal line
                Rectangle()
                    .fill(baselineColor)
                    .frame(height: 1.0)
                    .offset(y: 0)
                
                // Fine discrete vertical bars
                HStack(alignment: .bottom, spacing: barSpacing) {
                    ForEach(0..<visibleSlice.count, id: \.self) { index in
                        let value = visibleSlice[index]
                        let normalizedHeight = max(1.5, min(height, (CGFloat(value) / 100.0) * height))
                        
                        Rectangle()
                            .fill(barColor)
                            .frame(width: barWidth, height: normalizedHeight)
                    }
                }
            }
            .frame(width: geometry.size.width, height: height, alignment: .bottomLeading)
        }
        .frame(height: height)
    }
}
