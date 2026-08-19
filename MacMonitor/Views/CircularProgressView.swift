//
//  CircularProgressView.swift
//  MacMonitor
//

import SwiftUI

/// A premium circular gauge indicator with outer glow and animated arc.
public struct CircularProgressView: View {
    let percentage: Double
    let size: CGFloat
    let lineWidth: CGFloat
    let tintGradient: [Color]
    
    public init(
        percentage: Double,
        size: CGFloat = 52,
        lineWidth: CGFloat = 4.5,
        tintGradient: [Color] = [.blue, .cyan]
    ) {
        self.percentage = percentage
        self.size = size
        self.lineWidth = lineWidth
        self.tintGradient = tintGradient
    }
    
    private var normalized: Double {
        min(max(percentage, 0), 100) / 100.0
    }
    
    public var body: some View {
        ZStack {
            // Background track
            Circle()
                .stroke(Color.primary.opacity(0.08), lineWidth: lineWidth)
            
            // Active arc
            Circle()
                .trim(from: 0, to: CGFloat(normalized))
                .stroke(
                    AngularGradient(
                        colors: tintGradient + [tintGradient.first ?? .blue],
                        center: .center,
                        startAngle: .degrees(0),
                        endAngle: .degrees(360)
                    ),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut(duration: 0.5), value: percentage)
            
            // Inner label
            VStack(spacing: -1) {
                Text(String(format: "%.0f", percentage))
                    .font(.system(size: size * 0.28, weight: .heavy, design: .rounded))
                    .foregroundColor(.primary)
                    .contentTransition(.numericText())
                
                Text("%")
                    .font(.system(size: size * 0.14, weight: .semibold, design: .rounded))
                    .foregroundColor(.secondary)
            }
        }
        .frame(width: size, height: size)
        .accessibilityLabel("\(Int(percentage)) percent")
    }
}
