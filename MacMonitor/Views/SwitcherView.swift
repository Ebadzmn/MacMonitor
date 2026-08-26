//
//  SwitcherView.swift
//  MacMonitor
//
//  Modern, glassmorphic Unified Window & Project Switcher View.
//

import SwiftUI
import AppKit

public struct SwitcherView: View {
    @ObservedObject var manager: AppSwitcherManager

    public var body: some View {
        ZStack {
            // Glassmorphic Backdrop
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(.ultraThinMaterial)
                .background(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(Color.black.opacity(0.68))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.28),
                                    Color.white.opacity(0.08),
                                    Color.cyan.opacity(0.25)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.2
                        )
                )
                .shadow(color: Color.black.opacity(0.55), radius: 36, x: 0, y: 16)

            // Content
            VStack(spacing: 12) {
                // Header Bar
                HStack(spacing: 8) {
                    Image(systemName: "macwindow.on.rectangle")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.cyan)

                    Text("ACTIVE WINDOWS & PROJECTS")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundColor(.white.opacity(0.65))
                        .tracking(1.2)

                    Spacer()

                    HStack(spacing: 5) {
                        Circle()
                            .fill(Color.green)
                            .frame(width: 6, height: 6)

                        Text("\(manager.windows.count) Open")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(.white.opacity(0.75))
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Color.white.opacity(0.08)))
                }
                .padding(.horizontal, 22)
                .padding(.top, 14)

                // Window Carousel
                ScrollViewReader { proxy in
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 14) {
                            ForEach(Array(manager.windows.enumerated()), id: \.element.id) { index, window in
                                windowCard(window: window, index: index)
                                    .id(index)
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 6)
                    }
                    .onChange(of: manager.selectedIndex) { newIndex in
                        if manager.animationEnabled {
                            withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                                proxy.scrollTo(newIndex, anchor: .center)
                            }
                        } else {
                            proxy.scrollTo(newIndex, anchor: .center)
                        }
                    }
                }

                // Bottom Status Bar & Hotkeys
                HStack(spacing: 14) {
                    if let selected = manager.selectedWindow {
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(.cyan)

                            Text("\(selected.appName) — \(selected.projectName)")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.cyan.opacity(0.18)))
                    }

                    Spacer()

                    HStack(spacing: 10) {
                        hintPill(key: "Tab", desc: "Next")
                        hintPill(key: "↵ / ⌥ Release", desc: "Switch")
                        hintPill(key: "Esc", desc: "Cancel")
                    }
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 12)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(10)
    }

    // MARK: - Window Card

    private func windowCard(window: WindowItem, index: Int) -> some View {
        let isSelected = (index == manager.selectedIndex)

        return Button(action: {
            manager.selectedIndex = index
            manager.confirmSelection()
        }) {
            VStack(spacing: 6) {
                // Top Number Badge + Status Indicator
                HStack {
                    if index < 9 {
                        Text("\(index + 1)")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(isSelected ? .white : .white.opacity(0.5))
                            .frame(width: 18, height: 18)
                            .background(
                                Circle().fill(isSelected ? Color.cyan : Color.white.opacity(0.08))
                            )
                    }

                    Spacer()

                    if window.isMinimized {
                        Image(systemName: "minus.circle.fill")
                            .font(.system(size: 10))
                            .foregroundColor(.orange)
                    }
                }
                .frame(width: 100)

                // Large App Icon with glow when selected
                ZStack {
                    if isSelected {
                        Circle()
                            .fill(Color.cyan.opacity(0.30))
                            .frame(width: 52, height: 52)
                            .blur(radius: 8)
                    }

                    Image(nsImage: window.icon)
                        .resizable()
                        .interpolation(.high)
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 44, height: 44)
                        .shadow(color: Color.black.opacity(0.4), radius: 6, x: 0, y: 3)
                }

                // Project Name (Large Bold Title)
                Text(window.projectName)
                    .font(.system(size: 12, weight: isSelected ? .bold : .semibold, design: .rounded))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .frame(width: 104)

                // Subtitle / App Name
                Text(window.subtitle.isEmpty ? window.appName : window.subtitle)
                    .font(.system(size: 9.5, weight: .regular))
                    .foregroundColor(isSelected ? .cyan.opacity(0.9) : .white.opacity(0.55))
                    .lineLimit(1)
                    .frame(width: 104)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 10)
            .frame(width: 120, height: 136)
            .background(
                ZStack {
                    if isSelected {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color(red: 0.15, green: 0.45, blue: 0.95).opacity(0.42),
                                        Color(red: 0.08, green: 0.28, blue: 0.75).opacity(0.25)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(
                                        LinearGradient(
                                            colors: [Color.cyan, Color.blue],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        ),
                                        lineWidth: 1.6
                                    )
                            )
                            .shadow(color: Color.cyan.opacity(0.40), radius: 12, x: 0, y: 4)
                    } else {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Color.white.opacity(0.04))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(Color.white.opacity(0.06), lineWidth: 1)
                            )
                    }
                }
            )
        }
        .buttonStyle(.plain)
        .scaleEffect(isSelected ? 1.04 : 1.0)
        .animation(manager.animationEnabled ? .spring(response: 0.25, dampingFraction: 0.75) : nil, value: isSelected)
    }

    private func hintPill(key: String, desc: String) -> some View {
        HStack(spacing: 4) {
            Text(key)
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .padding(.horizontal, 4)
                .padding(.vertical, 1.5)
                .background(RoundedRectangle(cornerRadius: 4).fill(Color.white.opacity(0.12)))
                .foregroundColor(.white.opacity(0.8))

            Text(desc)
                .font(.system(size: 9, weight: .medium))
                .foregroundColor(.white.opacity(0.45))
        }
    }
}
