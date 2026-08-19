//
//  StatRow.swift
//  MacMonitor
//

import SwiftUI

public struct StatRow: View {
    let title: String
    let iconName: String
    let iconColor: Color
    let mainValue: String
    let subValue: String?
    let percentage: Double
    
    public init(
        title: String,
        iconName: String,
        iconColor: Color,
        mainValue: String,
        subValue: String? = nil,
        percentage: Double
    ) {
        self.title = title
        self.iconName = iconName
        self.iconColor = iconColor
        self.mainValue = mainValue
        self.subValue = subValue
        self.percentage = percentage
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .center) {
                Label {
                    Text(title)
                        .font(.system(size: 13, weight: .semibold))
                } icon: {
                    Image(systemName: iconName)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(iconColor)
                }
                
                Spacer()
                
                Text(mainValue)
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .contentTransition(.numericText())
            }
            
            if let subValue = subValue {
                HStack {
                    Text(subValue)
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(String(format: "%.0f%%", percentage))
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundColor(percentageColor(percentage))
                }
            }
            
            Gauge(value: min(max(percentage, 0.0), 100.0), in: 0...100) {
                // Empty label
            } currentValueLabel: {
                // Empty
            }
            .gaugeStyle(.linearCapacity)
            .tint(percentageGradient(percentage))
        }
        .padding(.vertical, 4)
    }
    
    private func percentageColor(_ value: Double) -> Color {
        if value > 85 {
            return .red
        } else if value > 70 {
            return .orange
        } else {
            return .secondary
        }
    }
    
    private func percentageGradient(_ value: Double) -> AnyShapeStyle {
        if value > 85 {
            return AnyShapeStyle(LinearGradient(colors: [.orange, .red], startPoint: .leading, endPoint: .trailing))
        } else if value > 70 {
            return AnyShapeStyle(LinearGradient(colors: [.yellow, .orange], startPoint: .leading, endPoint: .trailing))
        } else {
            return AnyShapeStyle(LinearGradient(colors: [.blue, .cyan], startPoint: .leading, endPoint: .trailing))
        }
    }
}
