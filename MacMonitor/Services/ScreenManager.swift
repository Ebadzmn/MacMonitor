//
//  ScreenManager.swift
//  MacMonitor
//

import AppKit

public final class ScreenManager {
    public static let shared = ScreenManager()

    private init() {}

    /// Gets the target screen where the user is currently working (active mouse screen or main screen)
    public func targetScreen() -> NSScreen {
        // Find screen containing current mouse pointer
        let mouseLocation = NSEvent.mouseLocation
        for screen in NSScreen.screens {
            if NSMouseInRect(mouseLocation, screen.frame, false) {
                return screen
            }
        }

        // Fallback to key window screen or main screen
        if let keyScreen = NSApplication.shared.keyWindow?.screen {
            return keyScreen
        }

        return NSScreen.main ?? NSScreen.screens.first!
    }

    /// Calculates centered frame for the switcher panel on the target screen
    public func centeredFrame(width: CGFloat, height: CGFloat, on screen: NSScreen) -> NSRect {
        let screenFrame = screen.visibleFrame
        let x = screenFrame.origin.x + (screenFrame.width - width) / 2.0
        let y = screenFrame.origin.y + (screenFrame.height - height) / 2.0
        return NSRect(x: x, y: y, width: width, height: height)
    }
}
