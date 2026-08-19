//
//  NetworkSpeedGraphView.swift
//  MacMonitor
//

import SwiftUI

/// A dual-line sparkline graph showing download and upload speed history with gradient fills.
public struct NetworkSpeedGraphView: View {
    let downloadHistory: [Double]
    let uploadHistory: [Double]
    
    public init(downloadHistory: [Double], uploadHistory: [Double]) {
        self.downloadHistory = downloadHistory
        self.uploadHistory = uploadHistory
    }
    
    public var body: some View {
        GeometryReader { geometry in
            let maxVal = max(
                downloadHistory.max() ?? 1.0,
                uploadHistory.max() ?? 1.0,
                1.0
            )
            
            ZStack {
                // Download fill
                Path { path in
                    let points = computePoints(for: downloadHistory, in: geometry.size, maxValue: maxVal)
                    guard points.count >= 2 else { return }
                    path.move(to: CGPoint(x: points[0].x, y: geometry.size.height))
                    path.addLine(to: points[0])
                    addCurvedSegments(to: &path, points: points)
                    path.addLine(to: CGPoint(x: points.last!.x, y: geometry.size.height))
                    path.closeSubpath()
                }
                .fill(
                    LinearGradient(
                        colors: [Color.green.opacity(0.25), Color.green.opacity(0.02)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                
                // Download line
                Path { path in
                    let points = computePoints(for: downloadHistory, in: geometry.size, maxValue: maxVal)
                    guard points.count >= 2 else { return }
                    path.move(to: points[0])
                    addCurvedSegments(to: &path, points: points)
                }
                .stroke(
                    LinearGradient(colors: [.green, .mint], startPoint: .leading, endPoint: .trailing),
                    style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round)
                )
                
                // Upload fill
                Path { path in
                    let points = computePoints(for: uploadHistory, in: geometry.size, maxValue: maxVal)
                    guard points.count >= 2 else { return }
                    path.move(to: CGPoint(x: points[0].x, y: geometry.size.height))
                    path.addLine(to: points[0])
                    addCurvedSegments(to: &path, points: points)
                    path.addLine(to: CGPoint(x: points.last!.x, y: geometry.size.height))
                    path.closeSubpath()
                }
                .fill(
                    LinearGradient(
                        colors: [Color.blue.opacity(0.2), Color.blue.opacity(0.02)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                
                // Upload line
                Path { path in
                    let points = computePoints(for: uploadHistory, in: geometry.size, maxValue: maxVal)
                    guard points.count >= 2 else { return }
                    path.move(to: points[0])
                    addCurvedSegments(to: &path, points: points)
                }
                .stroke(
                    LinearGradient(colors: [.blue, .cyan], startPoint: .leading, endPoint: .trailing),
                    style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round)
                )
            }
        }
        .animation(.easeInOut(duration: 0.35), value: downloadHistory)
        .animation(.easeInOut(duration: 0.35), value: uploadHistory)
    }
    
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
    
    private func computePoints(for data: [Double], in size: CGSize, maxValue: Double) -> [CGPoint] {
        guard data.count > 1 else { return [] }
        let stepX = size.width / CGFloat(data.count - 1)
        return data.enumerated().map { index, val in
            let clamped = max(val, 0.0)
            let normalized = maxValue > 0 ? clamped / maxValue : 0.0
            let y = size.height - (CGFloat(normalized) * size.height)
            return CGPoint(x: CGFloat(index) * stepX, y: y)
        }
    }
}
