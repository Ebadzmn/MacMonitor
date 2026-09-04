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
    @Published public var rawWindows: [WindowItem] = []
    @Published public var searchQuery: String = "" {
        didSet {
            updateFilteredWindows()
        }
    }
    @Published public var windows: [WindowItem] = []
    @Published public var selectedIndex: Int = 0
    @Published public var isAccessibilityGranted: Bool = false
    @Published public var matchedAppName: String? = nil

    // MARK: - Settings
    @AppStorage("switcher_enabled") public var enableAppSwitcher: Bool = false {
        didSet { updateMonitoringState() }
    }
    @AppStorage("switcher_showAppNames") public var showAppNames: Bool = false
    @AppStorage("switcher_animationEnabled") public var animationEnabled: Bool = false
    @AppStorage("switcher_includeMinimized") public var includeMinimizedApps: Bool = false
    @AppStorage("switcher_includeNoWindowApps") public var includeAppsWithoutVisibleWindows: Bool = false
    @AppStorage("switcher_showCurrentApp") public var showCurrentAppInSwitcher: Bool = false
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
        // Disabled by default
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

        self.rawWindows = activeWins
        self.searchQuery = ""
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

    public func updateFilteredWindows() {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        // 1. Empty query → restore full list of currently open apps/windows
        if query.isEmpty {
            self.matchedAppName = nil
            self.windows = rawWindows
            self.selectedIndex = min(selectedIndex, max(0, self.windows.count - 1))
            return
        }

        var results: [WindowItem] = []

        // Check if query matches a specific app provider directly (e.g. "ant", "xco", "vsc", "and", "cur", etc.)
        if let matchingProvider = AppRecentItemsRegistry.shared.matchingProvider(for: query) {
            self.matchedAppName = matchingProvider.appName

            // EXCLUSIVE TARGET APP MODE:
            // Show ONLY the matching app's open windows (strict bundle identifier match) + its recent projects.
            // Hide ALL other apps entirely.
            for win in rawWindows {
                if win.bundleIdentifier.lowercased() == matchingProvider.bundleIdentifier.lowercased() ||
                   win.appName.localizedCaseInsensitiveContains(matchingProvider.appName) {
                    results.append(win)
                }
            }

            // Append matching provider's recent projects
            let recentProjects = matchingProvider.fetchRecentItems(matching: query, limit: 35)
            for project in recentProjects {
                let alreadyShown = results.contains {
                    $0.projectName.caseInsensitiveCompare(project.name) == .orderedSame
                }
                if !alreadyShown {
                    results.append(AppRecentItemsRegistry.shared.convertToWindowItem(project, index: results.count + 1))
                }
            }
        } else {
            self.matchedAppName = nil

            // GENERAL SEARCH MODE:
            // Match open windows by appName or projectName
            for win in rawWindows {
                if win.appName.localizedCaseInsensitiveContains(query) ||
                   win.projectName.localizedCaseInsensitiveContains(query) {
                    results.append(win)
                }
            }

            // Also search recent projects across all registered providers
            let matchingRecent = AppRecentItemsRegistry.shared.search(query: query, limit: 15)
            for project in matchingRecent {
                let alreadyShown = results.contains {
                    $0.projectName.caseInsensitiveCompare(project.name) == .orderedSame
                }
                if !alreadyShown {
                    results.append(AppRecentItemsRegistry.shared.convertToWindowItem(project, index: results.count + 1))
                }
            }
        }

        self.windows = results
        self.selectedIndex = 0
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
            if let filePath = win.projectFilePath {
                // Open Recent Project directly with appropriate app
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.03) {
                    AppRecentItemsRegistry.shared.openPath(filePath, bundleIdentifier: win.bundleIdentifier)
                }
            } else {
                // Activate existing window
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.03) {
                    WindowManager.shared.activateWindowItem(win)
                }
            }
        }
    }

    public func appendSearchCharacter(_ char: String) {
        searchQuery += char
    }

    public func deleteSearchCharacter() {
        if !searchQuery.isEmpty {
            searchQuery.removeLast()
        }
    }

    public func clearSearch() {
        searchQuery = ""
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
            if !searchQuery.isEmpty {
                deleteSearchCharacter()
            } else {
                selectPrevious()
            }
        }
    }

    public func keyboardMonitorDidTypeCharacter(_ character: String) {
        if isPresented {
            appendSearchCharacter(character)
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
