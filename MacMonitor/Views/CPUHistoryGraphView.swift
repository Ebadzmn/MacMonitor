//
//  CPUHistoryGraphView.swift
//  MacMonitor
//

import SwiftUI

/// A smooth curved sparkline graph for CPU usage history with gradient fill.
public struct CPUHistoryGraphView: View {
    let history: [Double]
    let lineColors: [Color]
    let fillColors: [Color]
    
    public init(
        history: [Double],
        lineColors: [Color] = [.blue, .cyan],
        fillColors: [Color] = [Color.blue.opacity(0.25), Color.blue.opacity(0.0)]
    ) {
        self.history = history
        self.lineColors = lineColors
        self.fillColors = fillColors
    }
    
    public var body: some View {
        GeometryReader { geometry in
            let points = computePoints(in: geometry.size)
            
            ZStack {
                // Gradient fill beneath the curve
                Path { path in
                    guard points.count >= 2 else { return }
                    path.move(to: CGPoint(x: points[0].x, y: geometry.size.height))
                    path.addLine(to: points[0])
                    addCurvedSegments(to: &path, points: points)
                    path.addLine(to: CGPoint(x: points.last!.x, y: geometry.size.height))
                    path.closeSubpath()
                }
                .fill(
                    LinearGradient(colors: fillColors, startPoint: .top, endPoint: .bottom)
                )
                
                // Curved stroke line
                Path { path in
                    guard points.count >= 2 else { return }
                    path.move(to: points[0])
                    addCurvedSegments(to: &path, points: points)
                }
                .stroke(
                    LinearGradient(colors: lineColors, startPoint: .leading, endPoint: .trailing),
                    style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round)
                )
            }
        }
        .animation(.easeInOut(duration: 0.35), value: history)
    }
    
    /// Creates smooth curve control points between data points using Catmull-Rom spline approximation.
    private func addCurvedSegments(to path: inout Path, points: [CGPoint]) {
        for i in 1..<points.count {
            let prev = points[max(i - 1, 0)]
            let curr = points[i]
            let midX = (prev.x + curr.x) / 2.0
            path.addCurve(
                to: curr,
                control1: CGPoint(x: midX, y: prev.y),
                control2: CGPoint(x: midX, y: curr.y)
            )
        }
    }
    
    private func computePoints(in size: CGSize) -> [CGPoint] {
        guard history.count > 1 else { return [] }
        let stepX = size.width / CGFloat(history.count - 1)
        return history.enumerated().map { index, val in
            let clamped = min(max(val, 0.0), 100.0)
            let y = size.height - (CGFloat(clamped / 100.0) * size.height)
            return CGPoint(x: CGFloat(index) * stepX, y: y)
        }
    }
}
