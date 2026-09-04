//
//  SettingsView.swift
//  MacMonitor
//

import SwiftUI

public struct SettingsView: View {
    @ObservedObject var viewModel: MonitorViewModel
    @Environment(\.dismiss) private var dismiss
    public var onClose: (() -> Void)? = nil

    public init(viewModel: MonitorViewModel, onClose: (() -> Void)? = nil) {
        self.viewModel = viewModel
        self.onClose = onClose
    }
    
    public var body: some View {
        VStack(spacing: 0) {
            // Header Bar
            HStack {
                HStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [Color.blue, Color.cyan],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 24, height: 24)
                        
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.white)
                    }
                    
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Preferences")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        Text("Customize your Mac Monitor")
                            .font(.system(size: 9))
                            .foregroundColor(.white.opacity(0.4))
                    }
                }
                
                Spacer()
                
                Button(action: {
                    if let onClose = onClose {
                        onClose()
                    } else {
                        dismiss()
                    }
                }) {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.white.opacity(0.5))
                        .frame(width: 22, height: 22)
                        .background(
                            Circle()
                                .fill(Color.white.opacity(0.08))
                        )
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Color.white.opacity(0.03))
            
            Divider()
                .background(Color.white.opacity(0.08))
            
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 12) {
                    // Menu Bar Display Items Group
                    preferenceGroup(title: "MENU BAR DISPLAY") {
                        VStack(spacing: 1) {
                            preferenceToggleRow(title: "Show App Icon", icon: "cpu", color: Color(red: 0.3, green: 0.6, blue: 1.0), isOn: $viewModel.showIconInMenuBar, showDivider: true)
                            preferenceToggleRow(title: "Compact Mode", icon: "arrow.right.and.line.vertical.and.arrow.left", color: Color(red: 0.9, green: 0.5, blue: 0.2), isOn: $viewModel.useCompactMenuBar, showDivider: true)
                            preferenceToggleRow(title: "Auto-Compact on Screen Record", icon: "record.circle", color: Color(red: 1.0, green: 0.3, blue: 0.4), isOn: $viewModel.autoCompactOnRecording, showDivider: true)
                            preferenceToggleRow(title: "CPU Usage", icon: "cpu", color: Color(red: 0.3, green: 0.6, blue: 1.0), isOn: $viewModel.showCPUInMenuBar, showDivider: true)
                            preferenceToggleRow(title: "GPU Usage", icon: "square.stack.3d.up.fill", color: Color(red: 0.8, green: 0.4, blue: 1.0), isOn: $viewModel.showGPUInMenuBar, showDivider: true)
                            preferenceToggleRow(title: "RAM Usage", icon: "memorychip", color: Color(red: 0.3, green: 0.8, blue: 0.5), isOn: $viewModel.showRAMInMenuBar, showDivider: true)
                            preferenceToggleRow(title: "Storage Usage", icon: "internaldrive.fill", color: Color(red: 0.7, green: 0.4, blue: 1.0), isOn: $viewModel.showStorageInMenuBar, showDivider: true)
                            preferenceToggleRow(title: "Network Speed", icon: "network", color: Color(red: 1.0, green: 0.6, blue: 0.2), isOn: $viewModel.showNetworkInMenuBar, showDivider: false)
                        }
                    }
                    
                    // General Settings Group
                    preferenceGroup(title: "SYSTEM & STARTUP") {
                        preferenceToggleRow(title: "Launch at Login", icon: "power", color: Color(red: 0.2, green: 0.8, blue: 0.9), isOn: $viewModel.launchAtLogin, showDivider: false)
                    }
                    
                    // Update Rate Group
                    preferenceGroup(title: "REFRESH INTERVAL") {
                        HStack {
                            HStack(spacing: 8) {
                                Image(systemName: "timer")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundColor(.white.opacity(0.7))
                                Text("Update Rate")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundColor(.white.opacity(0.9))
                            }
                            
                            Spacer()
                            
                            Picker("", selection: $viewModel.updateIntervalSeconds) {
                                Text("1s").tag(1.0)
                                Text("2s").tag(2.0)
                                Text("5s").tag(5.0)
                            }
                            .pickerStyle(.segmented)
                            .frame(width: 120)
                            .scaleEffect(0.85, anchor: .trailing)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                    }
                    
                    // Account & Session
                    preferenceGroup(title: "USER ACCOUNT") {
                        HStack {
                            ZStack {
                                Circle()
                                    .fill(
                                        LinearGradient(
                                            colors: [.orange, .red],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .frame(width: 28, height: 28)
                                
                                Text(String(AuthService.shared.currentUser?.name.prefix(1) ?? "U"))
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(.white)
                            }
                            
                            VStack(alignment: .leading, spacing: 1) {
                                Text(AuthService.shared.currentUser?.name ?? "Logged In User")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(.white)
                                
                                Text(AuthService.shared.currentUser?.email ?? "Active Session")
                                    .font(.system(size: 9))
                                    .foregroundColor(.white.opacity(0.45))
                            }
                            
                            Spacer()
                            
                            Button(action: {
                                withAnimation {
                                    AuthService.shared.logout()
                                    if let onClose = onClose {
                                        onClose()
                                    }
                                }
                            }) {
                                Text("Sign Out")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundColor(.red.opacity(0.9))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(
                                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                                            .fill(Color.red.opacity(0.12))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                                    .strokeBorder(Color.red.opacity(0.3), lineWidth: 0.6)
                                            )
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                    }
                }
                .padding(12)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(
            ZStack {
                Color(red: 0.08, green: 0.08, blue: 0.12)
                
                RadialGradient(
                    colors: [Color.blue.opacity(0.1), Color.clear],
                    center: .topLeading,
                    startRadius: 0,
                    endRadius: 250
                )
            }
        )
    }


    private func preferenceGroup<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.35))
                .tracking(0.8)
                .padding(.leading, 4)
            
            VStack(spacing: 0) {
                content()
            }
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.white.opacity(0.04))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.06), lineWidth: 0.5)
                    )
            )
        }
    }
    
    private func preferenceToggleRow(title: String, icon: String, color: Color, isOn: Binding<Bool>, showDivider: Bool) -> some View {
        VStack(spacing: 0) {
            HStack {
                ZStack {
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(color.opacity(0.18))
                        .frame(width: 20, height: 20)
                    
                    Image(systemName: icon)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(color)
                }
                
                Text(title)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.white.opacity(0.9))
                
                Spacer()
                
                Toggle("", isOn: isOn)
                    .toggleStyle(.switch)
                    .labelsHidden()
                    .scaleEffect(0.68)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            
            if showDivider {
                Divider()
                    .background(Color.white.opacity(0.05))
                    .padding(.leading, 36)
            }
        }
    }
}

