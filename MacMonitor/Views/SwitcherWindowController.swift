//
//  SwitcherWindowController.swift
//  MacMonitor
//

import AppKit
import SwiftUI

public final class SwitcherWindowController {
    public static let shared = SwitcherWindowController()

    private var panel: NSPanel?
    private var hostingView: NSHostingView<SwitcherView>?

    private init() {}

    public func showWindow(manager: AppSwitcherManager) {
        let screen = ScreenManager.shared.targetScreen()
        let switcherView = SwitcherView(manager: manager)

        if panel == nil {
            let initialRect = NSRect(x: 0, y: 0, width: 600, height: 220)
            let newPanel = NSPanel(
                contentRect: initialRect,
                styleMask: [.borderless, .nonactivatingPanel],
                backing: .buffered,
                defer: false
            )

            newPanel.level = .popUpMenu
            newPanel.isOpaque = false
            newPanel.backgroundColor = .clear
            newPanel.hasShadow = true
            newPanel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
            newPanel.isMovableByWindowBackground = false
            newPanel.hidesOnDeactivate = false
            newPanel.ignoresMouseEvents = false

            let hostView = NSHostingView(rootView: switcherView)
            newPanel.contentView = hostView

            self.panel = newPanel
            self.hostingView = hostView
        } else {
            hostingView?.rootView = switcherView
        }

        guard let panel = panel else { return }

        let frame = calculateFrame(for: manager, on: screen)
        panel.setFrame(frame, display: true)
        panel.ignoresMouseEvents = false
        panel.alphaValue = 0.0
        panel.orderFrontRegardless()

        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.12
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().alphaValue = 1.0
        }
    }

    private func calculateFrame(for manager: AppSwitcherManager, on screen: NSScreen) -> NSRect {
        let count = max(1, manager.windows.count)
        let calculatedWidth = min(max(CGFloat(count) * 132 + 60, 480), screen.frame.width * 0.90)
        let calculatedHeight: CGFloat = 214
        return ScreenManager.shared.centeredFrame(width: calculatedWidth, height: calculatedHeight, on: screen)
    }

    public func hideWindow() {
        guard let panel = panel else { return }

        panel.ignoresMouseEvents = true
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.08
            context.timingFunction = CAMediaTimingFunction(name: .easeIn)
            panel.animator().alphaValue = 0.0
        }, completionHandler: {
            panel.orderOut(nil)
        })
    }
}
