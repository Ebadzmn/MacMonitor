//
//  SystemStatCard.swift
//  MacMonitor
//

import SwiftUI

/// Premium frosted-glass stat card with color-tinted material and refined typography.
public struct SystemStatCard<Content: View>: View {
    let title: String
    let iconName: String
    let iconColor: Color
    let mainMetric: String
    let subMetric: String?
    let content: Content
    
    public init(
        title: String,
        iconName: String,
        iconColor: Color,
        mainMetric: String,
        subMetric: String? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.iconName = iconName
        self.iconColor = iconColor
        self.mainMetric = mainMetric
        self.subMetric = subMetric
        self.content = content()
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Card header row
            HStack(alignment: .center, spacing: 8) {
                // Icon badge with subtle glow
                Image(systemName: iconName)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(iconColor)
                    .frame(width: 24, height: 24)
                    .background(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(iconColor.opacity(0.15))
                    )
                
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.primary.opacity(0.7))
                
                Spacer()
                
                // Big metric value – the visual focal point
                Text(mainMetric)
                    .font(.system(size: 20, weight: .heavy, design: .rounded))
                    .foregroundColor(.primary)
                    .contentTransition(.numericText())
                    .animation(.easeInOut(duration: 0.3), value: mainMetric)
            }
            
            // Content slot
            content
            
            // Sub-metric detail line
            if let subMetric = subMetric {
                Text(subMetric)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(.secondary)
            }
        }
        .padding(12)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(
                    Color.white.opacity(0.15),
                    lineWidth: 0.5
                )
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title), \(mainMetric), \(subMetric ?? "")")
    }
}
