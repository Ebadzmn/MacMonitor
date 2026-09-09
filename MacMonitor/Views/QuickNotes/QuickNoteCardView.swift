//
//  QuickNoteCardView.swift
//  MacMonitor
//

import SwiftUI

public struct QuickNoteCardView: View {
    let note: QuickNote
    let isSelected: Bool
    let onSelect: () -> Void
    let onTogglePin: () -> Void
    let onDelete: () -> Void

    @State private var isHovered: Bool = false

    private static let dateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateStyle = .none
        df.timeStyle = .short
        return df
    }()

    private static let dayFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "MMM d"
        return df
    }()

    public var body: some View {
        Button(action: onSelect) {
            VStack(alignment: .leading, spacing: 8) {
                // Header: Color Pill + Title + Pin Icon
                HStack(spacing: 8) {
                    Circle()
                        .fill(note.displayColor)
                        .frame(width: 8, height: 8)
                        .shadow(color: note.displayColor.opacity(0.6), radius: 3, x: 0, y: 0)

                    Text(note.displayTitle)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundColor(.white)
                        .lineLimit(1)

                    Spacer()

                    if note.isPinned {
                        Image(systemName: "pin.fill")
                            .font(.system(size: 10))
                            .foregroundColor(.orange)
                    }

                    Text(timeBadge(for: note.updatedAt))
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundColor(.white.opacity(0.45))
                }

                // Content Snippet (1-2 lines)
                Text(note.previewSnippet)
                    .font(.system(size: 11, weight: .regular))
                    .foregroundColor(.white.opacity(0.68))
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .lineSpacing(2)

                // Footer hover actions
                if isHovered {
                    HStack(spacing: 8) {
                        Spacer()

                        Button(action: onTogglePin) {
                            Image(systemName: note.isPinned ? "pin.slash" : "pin")
                                .font(.system(size: 10))
                                .foregroundColor(.white.opacity(0.7))
                        }
                        .buttonStyle(.plain)
                        .help(note.isPinned ? "Unpin note" : "Pin note to top")

                        Button(action: onDelete) {
                            Image(systemName: "trash")
                                .font(.system(size: 10))
                                .foregroundColor(.red.opacity(0.8))
                        }
                        .buttonStyle(.plain)
                        .help("Delete note")
                    }
                    .transition(.opacity)
                }
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                isSelected ? note.displayColor.opacity(0.2) : Color.white.opacity(isHovered ? 0.08 : 0.04),
                                Color.white.opacity(0.02)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(
                        isSelected ? note.displayColor.opacity(0.6) : (isHovered ? Color.white.opacity(0.2) : Color.white.opacity(0.08)),
                        lineWidth: isSelected ? 1.5 : 1
                    )
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                self.isHovered = hovering
            }
        }
    }

    private func timeBadge(for date: Date) -> String {
        if Calendar.current.isDateInToday(date) {
            return Self.dateFormatter.string(from: date)
        } else {
            return Self.dayFormatter.string(from: date)
        }
    }
}
