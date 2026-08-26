//
//  AppSwitcherSettingsView.swift
//  MacMonitor
//

import SwiftUI

public struct AppSwitcherSettingsView: View {
    @ObservedObject var manager = AppSwitcherManager.shared

    public init() {}

    public var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 14) {
                // Header & Quick Test Bar
                headerCard

                // Accessibility Permission Banner
                permissionBanner

                // General Configuration
                preferenceGroup(title: "GENERAL SETTINGS") {
                    VStack(spacing: 1) {
                        preferenceToggleRow(
                            title: "Enable Application Switcher",
                            subtitle: "Activates ⌥+Tab switcher overlay",
                            icon: "rectangle.2.swap",
                            color: .blue,
                            isOn: $manager.enableAppSwitcher,
                            showDivider: true
                        )

                        preferenceToggleRow(
                            title: "Show Application Names",
                            subtitle: "Displays app title under selection",
                            icon: "text.alignleft",
                            color: .cyan,
                            isOn: $manager.showAppNames,
                            showDivider: true
                        )

                        preferenceToggleRow(
                            title: "Enable Smooth Animations",
                            subtitle: "Subtle selection scale and blur transitions",
                            icon: "sparkles",
                            color: .purple,
                            isOn: $manager.animationEnabled,
                            showDivider: false
                        )
                    }
                }

                // Keyboard Shortcuts Reference
                preferenceGroup(title: "KEYBOARD SHORTCUTS") {
                    VStack(spacing: 8) {
                        shortcutRow(label: "Next Application", shortcut: "⌥ Tab")
                        Divider().background(Color.white.opacity(0.08))
                        shortcutRow(label: "Previous Application", shortcut: "⌥ Shift Tab")
                        Divider().background(Color.white.opacity(0.08))
                        shortcutRow(label: "Explore Windows / Projects", shortcut: "↵ / Space / ↓")
                        Divider().background(Color.white.opacity(0.08))
                        shortcutRow(label: "Open Selected Window", shortcut: "↵ / Release ⌥")
                        Divider().background(Color.white.opacity(0.08))
                        shortcutRow(label: "Back to Apps / Cancel", shortcut: "Esc / ⌫")
                    }
                    .padding(.vertical, 8)
                    .padding(.horizontal, 12)
                }

                // Application Filtering & Behavior
                preferenceGroup(title: "BEHAVIOR & FILTERING") {
                    VStack(spacing: 1) {
                        preferenceToggleRow(
                            title: "Include Minimized Applications",
                            subtitle: "Show apps that are minimized to Dock",
                            icon: "minus.circle.fill",
                            color: .orange,
                            isOn: $manager.includeMinimizedApps,
                            showDivider: true
                        )

                        preferenceToggleRow(
                            title: "Include Apps Without Visible Windows",
                            subtitle: "Show background GUI apps without active windows",
                            icon: "square.dashed",
                            color: .green,
                            isOn: $manager.includeAppsWithoutVisibleWindows,
                            showDivider: true
                        )

                        preferenceToggleRow(
                            title: "Show Currently Active App",
                            subtitle: "Keep the current application in switcher list",
                            icon: "app.dashed",
                            color: .indigo,
                            isOn: $manager.showCurrentAppInSwitcher,
                            showDivider: false
                        )
                    }
                }

                // Appearance Mode
                preferenceGroup(title: "APPEARANCE") {
                    HStack {
                        Label("Overlay Style", systemImage: "paintbrush.fill")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.white.opacity(0.9))

                        Spacer()

                        Picker("", selection: $manager.appearanceMode) {
                            Text("Dark Mode").tag("dark")
                            Text("Light Mode").tag("light")
                            Text("Follow System").tag("system")
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 200)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
        }
        .onAppear {
            manager.checkPermissions()
        }
    }

    // MARK: - Header Card

    private var headerCard: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color.blue, Color.cyan],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 36, height: 36)
                Image(systemName: "command.square.fill")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("MacMonitor Switcher")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text("Native ⌥+Tab App Switcher for macOS")
                    .font(.system(size: 10))
                    .foregroundColor(.white.opacity(0.5))
            }

            Spacer()

            Button(action: {
                manager.startSwitching()
            }) {
                HStack(spacing: 4) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 9))
                    Text("Test Switcher")
                        .font(.system(size: 11, weight: .semibold))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(
                    Capsule()
                        .fill(Color.blue.opacity(0.25))
                        .overlay(
                            Capsule().stroke(Color.blue.opacity(0.5), lineWidth: 1)
                        )
                )
                .foregroundColor(.white)
            }
            .buttonStyle(.plain)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white.opacity(0.04))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.white.opacity(0.08), lineWidth: 1)
                )
        )
    }

    // MARK: - Accessibility Banner

    private var permissionBanner: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: manager.isAccessibilityGranted ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(manager.isAccessibilityGranted ? .green : .orange)

                VStack(alignment: .leading, spacing: 2) {
                    Text(manager.isAccessibilityGranted ? "Accessibility Permission Active" : "Accessibility Access Required")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.white)
                    Text(manager.isAccessibilityGranted ? "Global ⌥+Tab keyboard events are active." : "Enable Accessibility in System Settings > Privacy & Security.")
                        .font(.system(size: 9))
                        .foregroundColor(.white.opacity(0.6))
                }

                Spacer()

                Button(action: {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                        NSWorkspace.shared.open(url)
                    }
                    manager.promptPermissions()
                }) {
                    Text(manager.isAccessibilityGranted ? "System Settings" : "Open Settings")
                        .font(.system(size: 10, weight: .semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(manager.isAccessibilityGranted ? Color.white.opacity(0.15) : Color.orange)
                        .foregroundColor(.white)
                        .cornerRadius(6)
                }
                .buttonStyle(.plain)
            }

            if !manager.isAccessibilityGranted {
                Text("Note: If you gave permission before rebuilding, remove MacMonitor (-) in System Settings > Accessibility and add it (+) back.")
                    .font(.system(size: 8.5))
                    .foregroundColor(.white.opacity(0.5))
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(manager.isAccessibilityGranted ? Color.green.opacity(0.12) : Color.orange.opacity(0.12))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(manager.isAccessibilityGranted ? Color.green.opacity(0.3) : Color.orange.opacity(0.3), lineWidth: 1)
                )
        )
    }

    // MARK: - Components

    private func shortcutRow(label: String, shortcut: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.white.opacity(0.85))

            Spacer()

            Text(shortcut)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.white.opacity(0.12))
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.white.opacity(0.2), lineWidth: 1))
                )
                .foregroundColor(.cyan)
        }
    }

    private func preferenceGroup<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 9, weight: .bold))
                .foregroundColor(.white.opacity(0.4))
                .padding(.leading, 4)

            VStack(spacing: 0) {
                content()
            }
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.white.opacity(0.04))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.white.opacity(0.06), lineWidth: 1)
                    )
            )
        }
    }

    private func preferenceToggleRow(
        title: String,
        subtitle: String,
        icon: String,
        color: Color,
        isOn: Binding<Bool>,
        showDivider: Bool
    ) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(color.opacity(0.2))
                        .frame(width: 24, height: 24)

                    Image(systemName: icon)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(color)
                }

                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.white.opacity(0.9))
                    Text(subtitle)
                        .font(.system(size: 9))
                        .foregroundColor(.white.opacity(0.45))
                }

                Spacer()

                Toggle("", isOn: isOn)
                    .toggleStyle(SwitchToggleStyle(tint: color))
                    .labelsHidden()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)

            if showDivider {
                Divider()
                    .background(Color.white.opacity(0.06))
                    .padding(.leading, 44)
            }
        }
    }
}
