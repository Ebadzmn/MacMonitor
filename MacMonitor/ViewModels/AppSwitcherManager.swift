//
//  AppSwitcherManager.swift
//  MacMonitor
//
//  Unified, instant Window & Project Switcher Manager.
//  Direct single-level window navigation, zero lag, seamless keyboard control.
//

import SwiftUI
import Combine
import AppKit

public final class AppSwitcherManager: ObservableObject, KeyboardMonitorDelegate {
    public static let shared = AppSwitcherManager()

    // MARK: - Published State
    @Published public var isPresented: Bool = false
    @Published public var windows: [WindowItem] = []
    @Published public var selectedIndex: Int = 0
    @Published public var isAccessibilityGranted: Bool = false

    // MARK: - Settings
    @AppStorage("switcher_enabled") public var enableAppSwitcher: Bool = true {
        didSet { updateMonitoringState() }
    }
    @AppStorage("switcher_showAppNames") public var showAppNames: Bool = true
    @AppStorage("switcher_animationEnabled") public var animationEnabled: Bool = true
    @AppStorage("switcher_includeMinimized") public var includeMinimizedApps: Bool = true
    @AppStorage("switcher_includeNoWindowApps") public var includeAppsWithoutVisibleWindows: Bool = false
    @AppStorage("switcher_showCurrentApp") public var showCurrentAppInSwitcher: Bool = true
    @AppStorage("switcher_appearance") public var appearanceMode: String = "dark"

    // MARK: - Active Key Monitors
    private var activeGlobalMonitor: Any?
    private var activeLocalMonitor: Any?

    // MARK: - Computed Properties
    public var selectedWindow: WindowItem? {
        guard !windows.isEmpty, selectedIndex >= 0, selectedIndex < windows.count else {
            return nil
        }
        return windows[selectedIndex]
    }

    private var permissionTimer: Timer?
    private var cancellables = Set<AnyCancellable>()

    private init() {
        checkPermissions()
        KeyboardMonitor.shared.delegate = self
        setupObservers()
        updateMonitoringState()
    }

    private func setupObservers() {
        NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)
            .sink { [weak self] _ in
                self?.checkPermissions()
            }
            .store(in: &cancellables)
    }

    public func checkPermissions() {
        let granted = KeyboardMonitor.isAccessibilityGranted()
        DispatchQueue.main.async {
            self.isAccessibilityGranted = granted
            if granted {
                self.stopPermissionPolling()
            } else {
                self.startPermissionPolling()
            }
            if self.enableAppSwitcher {
                KeyboardMonitor.shared.restartMonitoring()
                GlobalHotkeyManager.shared.setupGlobalHotkeys()
            }
        }
    }

    public func promptPermissions() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
        checkPermissions()
    }

    private func startPermissionPolling() {
        guard permissionTimer == nil else { return }
        permissionTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            let granted = KeyboardMonitor.isAccessibilityGranted()
            if granted != self.isAccessibilityGranted {
                DispatchQueue.main.async {
                    self.isAccessibilityGranted = granted
                    if granted {
                        self.stopPermissionPolling()
                    }
                }
            }
        }
    }

    private func stopPermissionPolling() {
        permissionTimer?.invalidate()
        permissionTimer = nil
    }

    private func updateMonitoringState() {
        if enableAppSwitcher {
            KeyboardMonitor.shared.startMonitoring()
            GlobalHotkeyManager.shared.setupGlobalHotkeys()
        } else {
            KeyboardMonitor.shared.stopMonitoring()
            GlobalHotkeyManager.shared.unregisterHotkeys()
        }
    }

    public func handleHotkeyTrigger(isShiftPressed: Bool) {
        if !isPresented {
            startSwitching(isShiftPressed: isShiftPressed)
        } else {
            if isShiftPressed {
                selectPrevious()
            } else {
                selectNext()
            }
        }
    }

    // MARK: - Switcher Actions

    public func startSwitching(isShiftPressed: Bool = false) {
        guard enableAppSwitcher else { return }

        let activeWins = WindowManager.shared.fetchAllActiveWindows(includeMinimized: includeMinimizedApps)
        guard !activeWins.isEmpty else { return }

        self.windows = activeWins

        if isShiftPressed {
            self.selectedIndex = activeWins.count - 1
        } else {
            self.selectedIndex = (activeWins.count > 1) ? 1 : 0
        }

        self.isPresented = true
        KeyboardMonitor.shared.setSwitcherActive(true)
        attachActiveKeyMonitors()
        SwitcherWindowController.shared.showWindow(manager: self)
    }

    public func selectNext() {
        guard !windows.isEmpty else { return }
        selectedIndex = (selectedIndex + 1) % windows.count
    }

    public func selectPrevious() {
        guard !windows.isEmpty else { return }
        selectedIndex = (selectedIndex - 1 + windows.count) % windows.count
    }

    public func selectIndex(_ index: Int) {
        guard !windows.isEmpty, index >= 0, index < windows.count else { return }
        selectedIndex = index
    }

    public func confirmSelection() {
        guard isPresented else { return }
        let targetWin = selectedWindow

        isPresented = false
        KeyboardMonitor.shared.setSwitcherActive(false)
        detachActiveKeyMonitors()
        SwitcherWindowController.shared.hideWindow()

        if let win = targetWin {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.03) {
                WindowManager.shared.activateWindowItem(win)
            }
        }
    }

    public func cancelSwitching() {
        guard isPresented else { return }
        forceDismiss()
    }

    public func forceDismiss() {
        guard isPresented else { return }
        isPresented = false
        KeyboardMonitor.shared.setSwitcherActive(false)
        detachActiveKeyMonitors()
        SwitcherWindowController.shared.hideWindow()
    }

    // MARK: - Active Key Monitors Management

    private func attachActiveKeyMonitors() {
        detachActiveKeyMonitors()

        activeGlobalMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.flagsChanged, .keyDown]) { [weak self] event in
            self?.handleActiveKeyEvent(event)
        }

        activeLocalMonitor = NSEvent.addLocalMonitorForEvents(matching: [.flagsChanged, .keyDown]) { [weak self] event in
            if self?.handleActiveKeyEvent(event) == true {
                return nil
            }
            return event
        }
    }

    private func detachActiveKeyMonitors() {
        if let g = activeGlobalMonitor {
            NSEvent.removeMonitor(g)
            activeGlobalMonitor = nil
        }
        if let l = activeLocalMonitor {
            NSEvent.removeMonitor(l)
            activeLocalMonitor = nil
        }
    }

    @discardableResult
    private func handleActiveKeyEvent(_ event: NSEvent) -> Bool {
        guard isPresented else { return false }

        if event.type == .flagsChanged {
            let isOption = event.modifierFlags.contains(.option)
            if !isOption {
                DispatchQueue.main.async {
                    self.confirmSelection()
                }
                return true
            }
        } else if event.type == .keyDown {
            let code = event.keyCode

            if code == 53 { // Esc
                DispatchQueue.main.async { self.cancelSwitching() }
                return true
            }
            if code == 36 || code == 76 || code == 49 { // Return / Enter / Space
                DispatchQueue.main.async { self.confirmSelection() }
                return true
            }
            if code == 124 || code == 125 { // Right / Down
                DispatchQueue.main.async { self.selectNext() }
                return true
            }
            if code == 123 || code == 126 { // Left / Up
                DispatchQueue.main.async { self.selectPrevious() }
                return true
            }
            if code == 48 { // Tab
                let isShift = event.modifierFlags.contains(.shift)
                DispatchQueue.main.async {
                    if isShift { self.selectPrevious() } else { self.selectNext() }
                }
                return true
            }
            let numberMap: [UInt16: Int] = [
                18: 0, 19: 1, 20: 2, 21: 3, 23: 4, 22: 5, 26: 6, 28: 7, 25: 8
            ]
            if let idx = numberMap[code] {
                DispatchQueue.main.async {
                    self.selectIndex(idx)
                    self.confirmSelection()
                }
                return true
            }
        }
        return false
    }

    // MARK: - KeyboardMonitorDelegate

    public func keyboardMonitorDidTriggerTab(isShiftPressed: Bool) {
        if !isPresented {
            startSwitching(isShiftPressed: isShiftPressed)
        } else {
            if isShiftPressed {
                selectPrevious()
            } else {
                selectNext()
            }
        }
    }

    public func keyboardMonitorDidReleaseOption() {
        if isPresented {
            confirmSelection()
        }
    }

    public func keyboardMonitorDidPressEscape() {
        if isPresented {
            cancelSwitching()
        }
    }

    public func keyboardMonitorDidPressReturn() {
        if isPresented {
            confirmSelection()
        }
    }

    public func keyboardMonitorDidPressSpace() {
        if isPresented {
            confirmSelection()
        }
    }

    public func keyboardMonitorDidPressBackspace() {
        if isPresented {
            selectPrevious()
        }
    }

    public func keyboardMonitorDidPressArrow(direction: KeyboardArrowDirection) {
        guard isPresented else { return }
        switch direction {
        case .right, .down:
            selectNext()
        case .left, .up:
            selectPrevious()
        }
    }

    public func keyboardMonitorDidPressNumber(index: Int) {
        guard isPresented else { return }
        selectIndex(index)
        confirmSelection()
    }
}
