//
//  GradientProgressBar.swift
//  MacMonitor
//

import SwiftUI

/// A custom capsule-shaped progress bar with gradient fill, matching premium utility aesthetics.
public struct GradientProgressBar: View {
    let value: Double
    let colors: [Color]
    let height: CGFloat
    
    public init(value: Double, colors: [Color] = [.blue, .cyan], height: CGFloat = 5) {
        self.value = value
        self.colors = colors
        self.height = height
    }
    
    private var normalized: CGFloat {
        CGFloat(min(max(value, 0), 100) / 100.0)
    }
    
    public var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                // Track
                Capsule()
                    .fill(Color.primary.opacity(0.08))
                
                // Fill
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: colors,
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: max(0, geometry.size.width * normalized))
                    .animation(.easeInOut(duration: 0.4), value: value)
            }
        }
        .frame(height: height)
        .accessibilityLabel("\(Int(value)) percent")
    }
}
