//
//  SwitcherView.swift
//  MacMonitor
//
//  Modern, Spotlight/Raycast-style Vertical Glassmorphic Switcher with Dropdown Sectioning.
//

import SwiftUI
import AppKit

public struct SwitcherView: View {
    @ObservedObject var manager: AppSwitcherManager
    @FocusState private var isSearchFocused: Bool

    // Separate active windows from discovered recent Xcode projects
    private var openWindows: [WindowItem] {
        manager.windows.filter { $0.projectFilePath == nil }
    }

    private var recentProjects: [WindowItem] {
        manager.windows.filter { $0.projectFilePath != nil }
    }

    public var body: some View {
        ZStack {
            // Glassmorphic Backdrop
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(.ultraThinMaterial)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(Color(red: 0.08, green: 0.09, blue: 0.12).opacity(0.84))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.25),
                                    Color.white.opacity(0.06),
                                    Color.cyan.opacity(0.20)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.2
                        )
                )
                .shadow(color: Color.black.opacity(0.65), radius: 32, x: 0, y: 16)

            // Content Container
            VStack(spacing: 0) {
                // Top Search Bar Section
                searchBarHeader
                    .padding(.horizontal, 16)
                    .padding(.top, 14)
                    .padding(.bottom, 12)

                Divider()
                    .background(Color.white.opacity(0.10))

                // Vertical List Section
                if manager.windows.isEmpty {
                    emptyStateView
                } else {
                    verticalList
                }

                Divider()
                    .background(Color.white.opacity(0.10))

                // Bottom Status & Navigation Footer
                bottomFooter
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(8)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                isSearchFocused = true
            }
        }
    }

    // MARK: - Search Bar Header

    private var searchBarHeader: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(manager.searchQuery.isEmpty ? .white.opacity(0.45) : .cyan)

            TextField("Search apps, windows, or projects...", text: $manager.searchQuery)
                .textFieldStyle(.plain)
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundColor(.white)
                .focused($isSearchFocused)

            if !manager.searchQuery.isEmpty {
                Button(action: {
                    manager.clearSearch()
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 13))
                        .foregroundColor(.white.opacity(0.55))
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 5) {
                Circle()
                    .fill(manager.windows.isEmpty ? Color.orange : Color.green)
                    .frame(width: 6, height: 6)

                Text("\(manager.windows.count)")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(.white.opacity(0.8))
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 3.5)
            .background(Capsule().fill(Color.white.opacity(0.08)))
        }
    }

    // MARK: - Vertical List

    private var verticalList: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: false) {
                LazyVStack(spacing: 4) {

                    ForEach(Array(manager.windows.enumerated()), id: \.element.id) { index, window in

                        // In search mode, insert inline section headers between groups
                        if !manager.searchQuery.isEmpty {
                            // Header before the first open window
                            if index == 0 && window.projectFilePath == nil && !openWindows.isEmpty {
                                let title = (manager.matchedAppName != nil) ? "\(manager.matchedAppName!.uppercased()) • OPEN WINDOWS" : "OPEN WINDOWS"
                                sectionHeaderView(
                                    title: title,
                                    count: openWindows.count,
                                    icon: "macwindow.on.rectangle",
                                    color: .cyan
                                )
                            }
                            // Header before the first recent project
                            if window.projectFilePath != nil &&
                               (index == 0 || manager.windows[index - 1].projectFilePath == nil) {
                                let title = (manager.matchedAppName != nil) ? "\(manager.matchedAppName!.uppercased()) • RECENT PROJECTS" : "RECENT PROJECTS"
                                sectionHeaderView(
                                    title: title,
                                    count: recentProjects.count,
                                    icon: "hammer.fill",
                                    color: .cyan
                                )
                            }
                        }

                        verticalRowItem(window: window, index: index)
                            .id(index)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
            }
            .onChange(of: manager.selectedIndex) { newIndex in
                if manager.animationEnabled {
                    withAnimation(.spring(response: 0.2, dampingFraction: 0.85)) {
                        proxy.scrollTo(newIndex, anchor: .center)
                    }
                } else {
                    proxy.scrollTo(newIndex, anchor: .center)
                }
            }
        }
    }

    // MARK: - Section Header View (Dropdown style)

    private func sectionHeaderView(title: String, count: Int, icon: String, color: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(color)

            Text(title)
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.65))
                .tracking(1.0)

            Spacer()

            Text("\(count)")
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .foregroundColor(.white.opacity(0.55))
                .padding(.horizontal, 5)
                .padding(.vertical, 1)
                .background(Capsule().fill(Color.white.opacity(0.08)))
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(Color(red: 0.08, green: 0.09, blue: 0.12).opacity(0.92))
        )
    }

    // MARK: - Vertical Row Item

    private func verticalRowItem(window: WindowItem, index: Int) -> some View {
        let isSelected = (index == manager.selectedIndex)
        let isRecentProject = (window.projectFilePath != nil)

        return Button(action: {
            manager.selectedIndex = index
            manager.confirmSelection()
        }) {
            HStack(spacing: 12) {
                // Shortcut badge / Number (only when search query is empty)
                if index < 9 && manager.searchQuery.isEmpty {
                    Text("\(index + 1)")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundColor(isSelected ? .white : .white.opacity(0.45))
                        .frame(width: 20, height: 20)
                        .background(
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .fill(isSelected ? Color.cyan.opacity(0.8) : Color.white.opacity(0.06))
                        )
                }

                // App Icon
                ZStack {
                    if isSelected {
                        Circle()
                            .fill(Color.cyan.opacity(0.25))
                            .frame(width: 34, height: 34)
                            .blur(radius: 4)
                    }

                    Image(nsImage: window.icon)
                        .resizable()
                        .interpolation(.high)
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 28, height: 28)
                        .shadow(color: Color.black.opacity(0.3), radius: 3, x: 0, y: 1.5)
                }

                // Title & Subtitle / Path
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(window.projectName)
                            .font(.system(size: 13, weight: isSelected ? .bold : .medium, design: .rounded))
                            .foregroundColor(.white)
                            .lineLimit(1)

                        if isRecentProject {
                            Text(window.appName)
                                .font(.system(size: 9, weight: .semibold, design: .rounded))
                                .foregroundColor(.cyan)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1.5)
                                .background(Capsule().fill(Color.cyan.opacity(0.18)))
                        } else if window.isMinimized {
                            Text("Minimized")
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundColor(.orange)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1.5)
                                .background(Capsule().fill(Color.orange.opacity(0.18)))
                        }
                    }

                    // Display App Name and Window subtitle clearly
                    HStack(spacing: 4) {
                        if !isRecentProject {
                            Text(window.appName)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(isSelected ? .cyan : .white.opacity(0.70))

                            if !window.subtitle.isEmpty && window.subtitle != window.appName && window.subtitle != "Xcode Project" {
                                Text("•")
                                    .font(.system(size: 10))
                                    .foregroundColor(.white.opacity(0.35))
                                Text(window.subtitle)
                                    .font(.system(size: 11, weight: .regular))
                                    .foregroundColor(.white.opacity(0.50))
                            }
                        } else {
                            Text(window.subtitle)
                                .font(.system(size: 11, weight: .regular))
                                .foregroundColor(isSelected ? .cyan.opacity(0.9) : .white.opacity(0.50))
                        }
                    }
                    .lineLimit(1)
                }

                Spacer()

                // Action Indicator on selection
                if isSelected {
                    HStack(spacing: 4) {
                        Text(isRecentProject ? "Open" : "Switch")
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .foregroundColor(.cyan)

                        Image(systemName: isRecentProject ? "arrow.up.forward.app" : "return")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.cyan)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.cyan.opacity(0.15)))
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(
                ZStack {
                    if isSelected {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color(red: 0.15, green: 0.45, blue: 0.95).opacity(0.35),
                                        Color(red: 0.08, green: 0.28, blue: 0.75).opacity(0.20)
                                    ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(Color.cyan.opacity(0.5), lineWidth: 1)
                            )
                    } else {
                        Color.clear
                    }
                }
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Empty State

    private var emptyStateView: some View {
        VStack(spacing: 10) {
            Spacer()
            Image(systemName: "magnifyingglass")
                .font(.system(size: 32))
                .foregroundColor(.white.opacity(0.25))

            Text("No matching windows or projects")
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.6))

            Text("Try typing an app name or project name")
                .font(.system(size: 11, weight: .regular))
                .foregroundColor(.white.opacity(0.35))
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.vertical, 20)
    }

    // MARK: - Bottom Footer

    private var bottomFooter: some View {
        HStack(spacing: 12) {
            if let selected = manager.selectedWindow {
                HStack(spacing: 6) {
                    if selected.projectFilePath != nil {
                        Image(systemName: "hammer.fill")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.cyan)

                        Text(selected.projectName)
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .lineLimit(1)

                        Text(selected.appName)
                            .font(.system(size: 9, weight: .semibold, design: .rounded))
                            .foregroundColor(.cyan.opacity(0.85))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(Capsule().fill(Color.cyan.opacity(0.15)))
                    } else {
                        Circle()
                            .fill(Color.green)
                            .frame(width: 6, height: 6)

                        Text(selected.appName)
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .lineLimit(1)

                        if !selected.projectName.isEmpty && selected.projectName != selected.appName {
                            Text("•")
                                .font(.system(size: 9))
                                .foregroundColor(.white.opacity(0.35))

                            Text(selected.projectName)
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundColor(.white.opacity(0.75))
                                .lineLimit(1)
                        }
                    }
                }
            }

            Spacer()

            HStack(spacing: 8) {
                hintPill(key: "↑ / ↓", desc: "Select")
                hintPill(key: "Tab", desc: "Next")
                hintPill(key: "↵", desc: actionHintText)
                hintPill(key: "Esc", desc: "Close")
            }
        }
    }

    private var actionHintText: String {
        guard let selected = manager.selectedWindow else { return "Switch" }
        if selected.projectFilePath != nil {
            return "Open in \(selected.appName)"
        }
        return "Switch"
    }

    private func hintPill(key: String, desc: String) -> some View {
        HStack(spacing: 4) {
            Text(key)
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .padding(.horizontal, 4)
                .padding(.vertical, 1.5)
                .background(RoundedRectangle(cornerRadius: 4).fill(Color.white.opacity(0.12)))
                .foregroundColor(.white.opacity(0.85))

            Text(desc)
                .font(.system(size: 9, weight: .medium))
                .foregroundColor(.white.opacity(0.45))
        }
    }
}
