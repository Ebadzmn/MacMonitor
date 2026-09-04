//
//  SystemMonitoringHeroCard.swift
//  MacMonitor
//
//  Hero Card for MenuBar popup featuring OneMenu "System Monitoring" Waveform and live status capsules.
//

import SwiftUI

/// Premium Hero card replicating the OneMenu "System Monitoring" look with live waveform spectrum and glassmorphic telemetry indicators.
public struct SystemMonitoringHeroCard: View {
    @ObservedObject var viewModel: MonitorViewModel
    
    public init(viewModel: MonitorViewModel) {
        self.viewModel = viewModel
    }
    
    public var body: some View {
        VStack(spacing: 0) {
            // Title Header
            HStack {
                Text("System Monitoring")
                    .font(.system(size: 15, weight: .semibold, design: .default))
                    .foregroundColor(.white.opacity(0.95))
                    .shadow(color: Color.blue.opacity(0.3), radius: 4)
                
                Spacer()
                
                // Live Activity Pulse Dot
                HStack(spacing: 5) {
                    Circle()
                        .fill(Color(red: 0.1, green: 0.85, blue: 0.5))
                        .frame(width: 6, height: 6)
                        .shadow(color: Color.green.opacity(0.8), radius: 3)
                    
                    Text("LIVE")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundColor(.white.opacity(0.6))
                }
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(
                    Capsule()
                        .fill(Color.white.opacity(0.06))
                        .overlay(
                            Capsule().strokeBorder(Color.white.opacity(0.08), lineWidth: 0.5)
                        )
                )
            }
            .padding(.horizontal, 14)
            .padding(.top, 12)
            .padding(.bottom, 8)
            
            // Full-Width Waveform Spectrum Graph
            WaveformSpectrumView(
                cpuUsage: viewModel.stats.cpu.usagePercentage,
                memoryUsage: viewModel.stats.memory.usagePercentage,
                history: viewModel.cpuHistory,
                height: 100,
                barColor: Color(red: 0.05, green: 0.45, blue: 0.98),
                glowColor: Color(red: 0.25, green: 0.75, blue: 1.0),
                baselineColor: Color(red: 0.05, green: 0.35, blue: 0.85)
            )
            .padding(.horizontal, 8)
            .padding(.bottom, 10)
            
            // Floating Telemetry Metric Capsules (CPU, RAM, Disk, Network)
            HStack(spacing: 8) {
                telemetryPill(
                    icon: "cpu",
                    title: "CPU",
                    value: String(format: "%.0f%%", viewModel.stats.cpu.usagePercentage),
                    color: Color(red: 0.2, green: 0.6, blue: 1.0)
                )
                
                telemetryPill(
                    icon: "memorychip",
                    title: "RAM",
                    value: String(format: "%.0f%%", viewModel.stats.memory.usagePercentage),
                    color: Color(red: 0.2, green: 0.8, blue: 0.6)
                )
                
                telemetryPill(
                    icon: "internaldrive",
                    title: "SSD",
                    value: String(format: "%.0f%%", viewModel.stats.storage.usagePercentage),
                    color: Color(red: 0.7, green: 0.4, blue: 1.0)
                )
                
                telemetryPill(
                    icon: "arrow.down.circle",
                    title: "NET",
                    value: viewModel.stats.network.formattedDownload,
                    color: Color(red: 1.0, green: 0.6, blue: 0.2)
                )
            }
            .padding(.horizontal, 10)
            .padding(.bottom, 12)
        }
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.06, green: 0.07, blue: 0.12),
                            Color(red: 0.03, green: 0.04, blue: 0.07)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.blue.opacity(0.35),
                            Color.white.opacity(0.06)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.8
                )
        )
        .shadow(color: Color.blue.opacity(0.12), radius: 10, x: 0, y: 4)
    }
    
    private func telemetryPill(icon: String, title: String, value: String, color: Color) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 9, weight: .bold))
                .foregroundColor(color)
            
            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .font(.system(size: 7, weight: .semibold))
                    .foregroundColor(.white.opacity(0.40))
                
                Text(value)
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundColor(.white.opacity(0.95))
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.white.opacity(0.04))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.06), lineWidth: 0.5)
                )
        )
    }
}
