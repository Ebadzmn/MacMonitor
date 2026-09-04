//
//  AltTabSearchView.swift
//  MacMonitor
//
//  Modern Spotlight/Raycast-style search overlay for application recent projects.
//

import SwiftUI
import AppKit

public struct AltTabSearchView: View {
    @ObservedObject var manager: AltTabSearchManager
    @FocusState private var isSearchFocused: Bool

    public init(manager: AltTabSearchManager) {
        self.manager = manager
    }

    public var body: some View {
        ZStack {
            // Glassmorphic Backdrop
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(.ultraThinMaterial)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Color(red: 0.08, green: 0.09, blue: 0.13).opacity(0.88))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.25),
                                    Color.white.opacity(0.06),
                                    Color.cyan.opacity(0.25)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.2
                        )
                )
                .shadow(color: Color.black.opacity(0.65), radius: 28, x: 0, y: 14)

            // Main Content Layout
            VStack(spacing: 0) {
                // Top Search Bar
                searchBarHeader
                    .padding(.horizontal, 16)
                    .padding(.top, 14)
                    .padding(.bottom, 12)

                Divider()
                    .background(Color.white.opacity(0.10))

                // Results or Suggestions List
                if manager.searchQuery.isEmpty {
                    defaultSuggestionsView
                } else if manager.results.isEmpty {
                    noResultsView
                } else {
                    resultsListView
                }

                Divider()
                    .background(Color.white.opacity(0.10))

                // Bottom Status & Navigation Footer
                bottomFooter
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
            }
        }
        .frame(width: 580, height: 420)
        .padding(6)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                isSearchFocused = true
            }
        }
        .onChange(of: manager.isPresented) { isPresented in
            if isPresented {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                    isSearchFocused = true
                }
            }
        }
    }

    // MARK: - Search Bar Header

    private var searchBarHeader: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(manager.searchQuery.isEmpty ? .white.opacity(0.45) : .cyan)

            TextField("Search Xcode, Antigravity, VS Code, or IDE projects...", text: $manager.searchQuery)
                .textFieldStyle(.plain)
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundColor(.white)
                .focused($isSearchFocused)
                .onSubmit {
                    manager.confirmSelection()
                }

            if !manager.searchQuery.isEmpty {
                Button(action: {
                    manager.searchQuery = ""
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 13))
                        .foregroundColor(.white.opacity(0.55))
                }
                .buttonStyle(.plain)

                HStack(spacing: 4) {
                    Circle()
                        .fill(manager.results.isEmpty ? Color.orange : Color.green)
                        .frame(width: 6, height: 6)

                    Text("\(manager.results.count)")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundColor(.white.opacity(0.85))
                }
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(Capsule().fill(Color.white.opacity(0.08)))
            }
        }
    }

    // MARK: - Results List View

    private var resultsListView: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: false) {
                LazyVStack(spacing: 4) {
                    ForEach(Array(manager.results.enumerated()), id: \.element.id) { index, item in
                        projectRowItem(item: item, index: index)
                            .id(index)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
            }
            .onChange(of: manager.selectedIndex) { newIndex in
                withAnimation(.spring(response: 0.2, dampingFraction: 0.85)) {
                    proxy.scrollTo(newIndex, anchor: .center)
                }
            }
        }
    }

    // MARK: - Row Item

    private func projectRowItem(item: RecentProjectItem, index: Int) -> some View {
        let isSelected = (index == manager.selectedIndex)

        return Button(action: {
            manager.selectIndex(index)
            manager.openItemDirectly(item)
        }) {
            HStack(spacing: 12) {
                // Number Index
                if index < 9 {
                    Text("\(index + 1)")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundColor(isSelected ? .white : .white.opacity(0.40))
                        .frame(width: 20, height: 20)
                        .background(
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .fill(isSelected ? Color.cyan.opacity(0.85) : Color.white.opacity(0.06))
                        )
                }

                // App Icon
                ZStack {
                    if isSelected {
                        Circle()
                            .fill(Color.cyan.opacity(0.25))
                            .frame(width: 32, height: 32)
                            .blur(radius: 3)
                    }

                    Image(nsImage: item.icon)
                        .resizable()
                        .interpolation(.high)
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 26, height: 26)
                        .shadow(color: Color.black.opacity(0.3), radius: 2, x: 0, y: 1)
                }

                // Title & Subtitle / Path
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(item.name)
                            .font(.system(size: 13, weight: isSelected ? .bold : .medium, design: .rounded))
                            .foregroundColor(.white)
                            .lineLimit(1)

                        Text(item.appName)
                            .font(.system(size: 9, weight: .semibold, design: .rounded))
                            .foregroundColor(.cyan)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1.5)
                            .background(Capsule().fill(Color.cyan.opacity(0.18)))
                    }

                    Text(item.subtitle)
                        .font(.system(size: 11, weight: .regular))
                        .foregroundColor(isSelected ? .white.opacity(0.85) : .white.opacity(0.45))
                        .lineLimit(1)
                }

                Spacer()

                // Action Indicator on Selection
                if isSelected {
                    HStack(spacing: 4) {
                        Text("Open in \(item.appName)")
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .foregroundColor(.cyan)

                        Image(systemName: "arrow.up.forward.app.fill")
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
                                    .stroke(Color.cyan.opacity(0.50), lineWidth: 1)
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

    // MARK: - Default Suggestions View

    private var defaultSuggestionsView: some View {
        VStack(spacing: 12) {
            Spacer()

            ZStack {
                Circle()
                    .fill(Color.cyan.opacity(0.12))
                    .frame(width: 54, height: 54)

                Image(systemName: "square.stack.3d.up.fill")
                    .font(.system(size: 24))
                    .foregroundColor(.cyan)
            }

            VStack(spacing: 4) {
                Text("Search Recent Projects & Workspaces")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(.white.opacity(0.9))

                Text("Type 'xcode', 'antigravity', 'vscode', or 'ide' to browse recent projects")
                    .font(.system(size: 11, weight: .regular))
                    .foregroundColor(.white.opacity(0.5))
            }

            HStack(spacing: 8) {
                suggestionChip(title: "xcode", query: "xcode")
                suggestionChip(title: "antigravity", query: "antigravity")
                suggestionChip(title: "vscode", query: "vscode")
                suggestionChip(title: "ide", query: "ide")
            }
            .padding(.top, 4)

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.vertical, 20)
    }

    private func suggestionChip(title: String, query: String) -> some View {
        Button(action: {
            manager.searchQuery = query
        }) {
            HStack(spacing: 4) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 9))
                Text(title)
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
            }
            .foregroundColor(.cyan)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(Color.cyan.opacity(0.12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .stroke(Color.cyan.opacity(0.25), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - No Results View

    private var noResultsView: some View {
        VStack(spacing: 10) {
            Spacer()
            Image(systemName: "questionmark.folder")
                .font(.system(size: 32))
                .foregroundColor(.white.opacity(0.25))

            Text("No recent projects found")
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.6))

            Text("Try searching by project name, 'xcode', or workspace")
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
            if let selected = manager.selectedItem {
                HStack(spacing: 6) {
                    Image(systemName: "hammer.fill")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.cyan)

                    Text(selected.name)
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .lineLimit(1)

                    Text(selected.appName)
                        .font(.system(size: 9, weight: .semibold, design: .rounded))
                        .foregroundColor(.cyan.opacity(0.85))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(Capsule().fill(Color.cyan.opacity(0.15)))
                }
            } else {
                Text("Alt+Tab Project Search")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundColor(.white.opacity(0.5))
            }

            Spacer()

            HStack(spacing: 8) {
                hintPill(key: "↑ / ↓", desc: "Select")
                hintPill(key: "↵", desc: "Open")
                hintPill(key: "Esc", desc: "Close")
            }
        }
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
