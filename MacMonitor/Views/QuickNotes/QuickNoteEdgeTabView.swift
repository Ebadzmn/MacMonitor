//
//  QuickNoteEdgeTabView.swift
//  MacMonitor
//

import SwiftUI

public struct QuickNoteEdgeTabView: View {
    let note: QuickNote
    let isSelected: Bool
    let onSelect: () -> Void

    @State private var isHovered: Bool = false

    public var body: some View {
        Button(action: onSelect) {
            VStack(spacing: 8) {
                // Indicator dots at top of tab (matching user image)
                HStack(spacing: 3.5) {
                    Circle()
                        .fill(dotColor(for: note))
                        .frame(width: 4.5, height: 4.5)

                    if note.title.uppercased().contains("NEW") || note.isPinned {
                        Circle()
                            .fill(dotColor(for: note).opacity(0.8))
                            .frame(width: 4.5, height: 4.5)
                    }
                }
                .padding(.top, 14)

                // Rotated uppercase label reading top-to-bottom (+90 deg)
                Text(note.displayTitle.uppercased())
                    .font(.system(size: 8.5, weight: .semibold, design: .rounded))
                    .foregroundColor(Color(hex: "#1F2937")?.opacity(0.88) ?? .black)
                    .tracking(0.8)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .fixedSize(horizontal: true, vertical: false)
                    .frame(width: 84)
                    .rotationEffect(.degrees(90))
                    .frame(width: 16, height: 84)

                Spacer(minLength: 8)
            }
            .frame(width: 36, height: 125)
            .background(
                // Smooth rounded pill flap anchored cleanly to the edge
                UnevenRoundedRectangle(
                    topLeadingRadius: 0,
                    bottomLeadingRadius: 0,
                    bottomTrailingRadius: 18,
                    topTrailingRadius: 18,
                    style: .continuous
                )
                .fill(note.displayColor)
                .shadow(color: Color.black.opacity(isHovered ? 0.25 : 0.14), radius: isHovered ? 7 : 3.5, x: 2.5, y: 1.5)
            )
            .overlay(
                UnevenRoundedRectangle(
                    topLeadingRadius: 0,
                    bottomLeadingRadius: 0,
                    bottomTrailingRadius: 18,
                    topTrailingRadius: 18,
                    style: .continuous
                )
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(0.55), Color.black.opacity(0.06)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.8
                )
            )
            .offset(x: isHovered || isSelected ? 5 : 0)
            .animation(.easeOut(duration: 0.16), value: isHovered)
            .animation(.easeOut(duration: 0.16), value: isSelected)
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            self.isHovered = hovering
        }
    }

    private func dotColor(for note: QuickNote) -> Color {
        if note.colorHex == "#DDD6FE" || note.colorHex == "#C4B5FD" {
            return Color(hex: "#7C3AED") ?? .purple
        } else if note.colorHex == "#93C5FD" {
            return Color(hex: "#2563EB") ?? .blue
        } else if note.colorHex == "#FDE68A" {
            return Color(hex: "#D97706") ?? .orange
        } else {
            return Color(hex: "#4B5563") ?? .gray
        }
    }
}
