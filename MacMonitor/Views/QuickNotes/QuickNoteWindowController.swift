//
//  QuickNoteWindowController.swift
//  MacMonitor
//

import AppKit
import SwiftUI

public final class QuickNoteWindowController {
    public static let shared = QuickNoteWindowController()

    private var panel: NSPanel?
    private var hostingView: NSHostingView<QuickNotesView>?
    private var isVisible: Bool = false

    // Dimensions: Expanded width vs collapsed tabs width
    private let fullWindowWidth: CGFloat = 390
    private let fullWindowHeight: CGFloat = 640

    private init() {}

    public func toggle() {
        if isVisible {
            hide()
        } else {
            show()
        }
    }

    public func show() {
        let screen = NSScreen.main ?? NSScreen.screens.first
        guard let screen = screen else { return }

        let quickNotesView = QuickNotesView(onClose: { [weak self] in
            self?.hide()
        })

        if panel == nil {
            let initialRect = NSRect(x: 0, y: 0, width: fullWindowWidth, height: fullWindowHeight)
            let newPanel = QuickNotePanel(
                contentRect: initialRect,
                styleMask: [.borderless, .titled, .fullSizeContentView],
                backing: .buffered,
                defer: false
            )

            newPanel.titleVisibility = .hidden
            newPanel.titlebarAppearsTransparent = true
            newPanel.isMovable = false
            newPanel.level = .floating
            newPanel.isOpaque = false
            newPanel.backgroundColor = .clear
            newPanel.hasShadow = false
            newPanel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
            newPanel.isMovableByWindowBackground = false
            newPanel.hidesOnDeactivate = false
            newPanel.ignoresMouseEvents = false

            let hostView = NSHostingView(rootView: quickNotesView)
            newPanel.contentView = hostView

            self.panel = newPanel
            self.hostingView = hostView
        } else {
            hostingView?.rootView = quickNotesView
        }

        guard let panel = panel else { return }

        let screenFrame = screen.visibleFrame
        // Exactly pinned to left edge of screen (minX: 0)
        let targetX = screenFrame.minX
        let targetY = screenFrame.minY + (screenFrame.height - fullWindowHeight) / 2
        let targetFrame = NSRect(x: targetX, y: targetY, width: fullWindowWidth, height: fullWindowHeight)

        panel.setFrame(targetFrame, display: true)
        panel.alphaValue = 0.0
        panel.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)

        isVisible = true

        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.2
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().alphaValue = 1.0
        }
    }

    public func hide() {
        guard let panel = panel, isVisible else { return }

        isVisible = false

        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.16
            context.timingFunction = CAMediaTimingFunction(name: .easeIn)
            panel.animator().alphaValue = 0.0
        }, completionHandler: {
            panel.orderOut(nil)
        })
    }
}

public final class QuickNotePanel: NSPanel {
    public override var canBecomeKey: Bool {
        return true
    }

    public override var canBecomeMain: Bool {
        return true
    }
}
