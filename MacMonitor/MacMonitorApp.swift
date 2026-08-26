//
//  MacMonitorApp.swift
//  MacMonitor
//

import SwiftUI
import AppKit

@main
struct MacMonitorApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

public class AppDelegate: NSObject, NSApplicationDelegate {
    var menuBarController: MenuBarController?

    public func applicationDidFinishLaunching(_ notification: Notification) {
        // 1. Prevent AppKit from terminating when last window closes
        NSApplication.shared.setActivationPolicy(.accessory)
        
        // 2. Initialize App Switcher background listener
        _ = AppSwitcherManager.shared
        
        // 3. Initialize Native NSStatusItem & NSPopover Manager
        menuBarController = MenuBarController.shared
    }
}
