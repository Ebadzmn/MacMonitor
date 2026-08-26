//
//  MRUManager.swift
//  MacMonitor
//

import AppKit
import Combine

public final class MRUManager: ObservableObject {
    public static let shared = MRUManager()

    @Published private(set) var mruPIDs: [pid_t] = []
    private let lock = NSLock()

    private init() {
        setupObservers()
        initialPopulate()
    }

    private func setupObservers() {
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(applicationDidActivate(_:)),
            name: NSWorkspace.didActivateApplicationNotification,
            object: nil
        )
    }

    private func initialPopulate() {
        // Collect currently running regular applications
        let runningApps = NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular }
        
        lock.lock()
        defer { lock.unlock() }
        
        // Put frontmost application at top if available
        if let front = NSWorkspace.shared.frontmostApplication, front.activationPolicy == .regular {
            mruPIDs.append(front.processIdentifier)
        }
        
        for app in runningApps {
            if !mruPIDs.contains(app.processIdentifier) {
                mruPIDs.append(app.processIdentifier)
            }
        }
    }

    @objc private func applicationDidActivate(_ notification: Notification) {
        guard let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else {
            return
        }

        // Ignore our own app from MRU top so we don't switch to ourselves
        let myPID = ProcessInfo.processInfo.processIdentifier
        if app.processIdentifier == myPID {
            return
        }

        recordActivation(for: app.processIdentifier)
    }

    public func recordActivation(for pid: pid_t) {
        let myPID = ProcessInfo.processInfo.processIdentifier
        if pid == myPID { return }

        lock.lock()
        defer { lock.unlock() }

        if let index = mruPIDs.firstIndex(of: pid) {
            mruPIDs.remove(at: index)
        }
        mruPIDs.insert(pid, at: 0)
    }

    /// Sorts a given list of running applications based on MRU order
    public func sortMRU(applications: [NSRunningApplication]) -> [NSRunningApplication] {
        lock.lock()
        let currentMRU = mruPIDs
        lock.unlock()

        var pidToIndex: [pid_t: Int] = [:]
        for (idx, pid) in currentMRU.enumerated() {
            pidToIndex[pid] = idx
        }

        return applications.sorted { app1, app2 in
            let idx1 = pidToIndex[app1.processIdentifier] ?? Int.max
            let idx2 = pidToIndex[app2.processIdentifier] ?? Int.max
            if idx1 != idx2 {
                return idx1 < idx2
            }
            // Fallback to localized name if neither in MRU list
            return (app1.localizedName ?? "") < (app2.localizedName ?? "")
        }
    }
}
