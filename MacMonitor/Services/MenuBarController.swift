//
//  MenuBarController.swift
//  MacMonitor
//

import AppKit
import SwiftUI
import Combine

public final class MenuBarController: NSObject {
    public static let shared = MenuBarController()

    private var statusItem: NSStatusItem?
    private var popover: NSPopover?
    private let viewModel = MonitorViewModel()
    private var cancellables = Set<AnyCancellable>()
    private var customHostingView: NSHostingView<MenuBarLabelView>?

    private override init() {
        super.init()
        setupStatusItem()
        setupPopover()
        setupCombineObservers()
    }

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = item.button {
            button.target = self
            button.action = #selector(statusItemClicked(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            
            // Embed dynamic SwiftUI hosting view inside NSStatusBarButton
            let labelView = MenuBarLabelView(viewModel: viewModel)
            let hosting = NSHostingView(rootView: labelView)
            hosting.translatesAutoresizingMaskIntoConstraints = false
            button.addSubview(hosting)
            
            NSLayoutConstraint.activate([
                hosting.leadingAnchor.constraint(equalTo: button.leadingAnchor, constant: 4),
                hosting.trailingAnchor.constraint(equalTo: button.trailingAnchor, constant: -4),
                hosting.topAnchor.constraint(equalTo: button.topAnchor),
                hosting.bottomAnchor.constraint(equalTo: button.bottomAnchor)
            ])
            
            self.customHostingView = hosting
        }
        self.statusItem = item
        updateButtonWidth()
    }

    private func setupPopover() {
        let newPopover = NSPopover()
        newPopover.behavior = .transient
        newPopover.animates = true
        newPopover.contentViewController = NSHostingController(rootView: MenuBarView(viewModel: viewModel))
        self.popover = newPopover
    }

    private func setupCombineObservers() {
        viewModel.objectWillChange
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.updateButtonWidth()
            }
            .store(in: &cancellables)
    }

    private func updateButtonWidth() {
        guard let button = statusItem?.button, let hostingView = customHostingView else { return }
        let targetSize = hostingView.fittingSize
        let width = max(targetSize.width + 8, 30)
        button.frame.size.width = width
    }

    @objc private func statusItemClicked(_ sender: NSStatusBarButton) {
        guard let popover = popover, let button = statusItem?.button else { return }

        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp {
            showContextMenu(button: button)
            return
        }

        if popover.isShown {
            popover.performClose(sender)
        } else {
            NSApp.activate(ignoringOtherApps: true)
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }

    private func showContextMenu(button: NSStatusBarButton) {
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Quit MacMonitor", action: #selector(quitApp), keyEquivalent: "q"))

        for item in menu.items {
            item.target = self
        }

        statusItem?.menu = menu
        statusItem?.button?.performClick(nil)
        statusItem?.menu = nil
    }

    @objc private func quitApp() {
        NSApplication.shared.terminate(nil)
    }
}

// MARK: - MenuBarLabelView helper for Status Item rendering

struct MenuBarLabelView: View {
    @ObservedObject var viewModel: MonitorViewModel

    var body: some View {
        HStack(spacing: 3) {
            if viewModel.showIconInMenuBar {
                Image(systemName: "cpu")
                    .font(.system(size: 9, weight: .bold))
            }
            if !menuBarTitle.isEmpty {
                Text(menuBarTitle)
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .foregroundColor(.primary)
            }
        }
        .padding(.horizontal, 2)
    }

    private var isCompact: Bool {
        return viewModel.useCompactMenuBar || (viewModel.autoCompactOnRecording && viewModel.isScreenRecordingActive)
    }

    private var menuBarTitle: String {
        var components: [String] = []

        if isCompact {
            if viewModel.showCPUInMenuBar {
                components.append(String(format: "C:%.0f%%", viewModel.stats.cpu.usagePercentage))
            }
            if viewModel.showGPUInMenuBar {
                components.append(String(format: "G:%.0f%%", viewModel.stats.gpu.usagePercentage))
            }
            if viewModel.showRAMInMenuBar {
                components.append(String(format: "R:%.0f%%", viewModel.stats.memory.usagePercentage))
            }
            if viewModel.showStorageInMenuBar {
                components.append(String(format: "S:%.0f%%", viewModel.stats.storage.usagePercentage))
            }
            if viewModel.showNetworkInMenuBar {
                let dl = formatCompactSpeed(viewModel.stats.network.downloadBytesPerSecond)
                let ul = formatCompactSpeed(viewModel.stats.network.uploadBytesPerSecond)
                components.append("↓\(dl) ↑\(ul)")
            }
        } else {
            if viewModel.showCPUInMenuBar {
                components.append(String(format: "CPU %.0f%%", viewModel.stats.cpu.usagePercentage))
            }
            if viewModel.showGPUInMenuBar {
                components.append(String(format: "GPU %.0f%%", viewModel.stats.gpu.usagePercentage))
            }
            if viewModel.showRAMInMenuBar {
                components.append(String(format: "RAM %.0f%%", viewModel.stats.memory.usagePercentage))
            }
            if viewModel.showStorageInMenuBar {
                components.append(String(format: "SSD %.0f%%", viewModel.stats.storage.usagePercentage))
            }
            if viewModel.showNetworkInMenuBar {
                let dl = viewModel.stats.network.formattedDownload
                let ul = viewModel.stats.network.formattedUpload
                components.append("↓\(dl) ↑\(ul)")
            }
        }

        if components.isEmpty {
            return viewModel.showIconInMenuBar ? "" : "MacMonitor"
        }

        return components.joined(separator: isCompact ? " " : " · ")
    }

    private func formatCompactSpeed(_ bytesPerSecond: Double) -> String {
        if bytesPerSecond < 1024 {
            return "0K"
        } else if bytesPerSecond < 1024 * 1024 {
            return String(format: "%.0fK", bytesPerSecond / 1024.0)
        } else {
            return String(format: "%.1fM", bytesPerSecond / (1024.0 * 1024.0))
        }
    }
}
