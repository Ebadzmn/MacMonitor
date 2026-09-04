//
//  AltTabOverlayWindowController.swift
//  MacMonitor
//
//  Window controller for presenting the floating glassmorphic Alt+Tab Search Overlay.
//

import AppKit
import SwiftUI

final class AltTabSearchPanel: NSPanel {
    override var canBecomeKey: Bool {
        return true
    }
    override var canBecomeMain: Bool {
        return true
    }
}

public final class AltTabOverlayWindowController: NSWindowController {
    public static let shared = AltTabOverlayWindowController()

    private var panel: AltTabSearchPanel?
    private var localEventMonitor: Any?
    private weak var currentManager: AltTabSearchManager?

    private init() {
        super.init(window: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    public func showWindow(manager: AltTabSearchManager) {
        self.currentManager = manager

        if panel == nil {
            createPanel(with: manager)
        } else {
            let hosting = NSHostingView(rootView: AltTabSearchView(manager: manager))
            panel?.contentView = hosting
        }

        guard let panel = panel else { return }

        // Position in center of active screen
        if let screen = NSScreen.main {
            let screenRect = screen.visibleFrame
            let panelWidth: CGFloat = 592
            let panelHeight: CGFloat = 432
            let x = screenRect.midX - (panelWidth / 2)
            let y = screenRect.midY - (panelHeight / 2) + 50 // Slightly higher than center
            panel.setFrame(NSRect(x: x, y: y, width: panelWidth, height: panelHeight), display: true)
        }

        setupLocalEventMonitor()

        panel.alphaValue = 0
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
        panel.makeFirstResponder(panel.contentView)

        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.12
            panel.animator().alphaValue = 1.0
        }
    }

    public func hideWindow() {
        removeLocalEventMonitor()

        guard let panel = panel, panel.isVisible else { return }

        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.08
            panel.animator().alphaValue = 0.0
        }, completionHandler: {
            panel.orderOut(nil)
        })
    }

    private func createPanel(with manager: AltTabSearchManager) {
        let p = AltTabSearchPanel(
            contentRect: NSRect(x: 0, y: 0, width: 592, height: 432),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )

        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = false
        p.level = .floating
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        p.isMovableByWindowBackground = true
        p.becomesKeyOnlyIfNeeded = false

        let hosting = NSHostingView(rootView: AltTabSearchView(manager: manager))
        p.contentView = hosting

        self.panel = p
        self.window = p
    }

    private func setupLocalEventMonitor() {
        removeLocalEventMonitor()

        localEventMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self = self, let manager = self.currentManager, manager.isPresented else {
                return event
            }

            let code = event.keyCode
            let isShift = event.modifierFlags.contains(.shift)

            if code == 53 { // Escape
                manager.hide()
                return nil
            }
            if code == 36 || code == 76 { // Return / Enter
                manager.confirmSelection()
                return nil
            }
            if code == 125 { // Down arrow
                manager.selectNext()
                return nil
            }
            if code == 126 { // Up arrow
                manager.selectPrevious()
                return nil
            }
            if code == 48 { // Tab
                if isShift {
                    manager.selectPrevious()
                } else {
                    manager.selectNext()
                }
                return nil
            }

            return event
        }
    }

    private func removeLocalEventMonitor() {
        if let monitor = localEventMonitor {
            NSEvent.removeMonitor(monitor)
            localEventMonitor = nil
        }
    }
}
