//
//  ClipboardMonitor.swift
//  MacMonitor
//

import Foundation
import AppKit
import Combine

public struct ClipboardItem: Identifiable, Equatable, Codable {
    public let id: UUID
    public let text: String
    public let timestamp: Date
    
    public init(id: UUID = UUID(), text: String, timestamp: Date = Date()) {
        self.id = id
        self.text = text
        self.timestamp = timestamp
    }
}

@MainActor
public final class ClipboardMonitor: ObservableObject {
    @Published public private(set) var items: [ClipboardItem] = []
    
    private var lastChangeCount: Int = 0
    private var timer: Timer?
    private let maxItems = 50
    
    public init() {
        self.lastChangeCount = NSPasteboard.general.changeCount
        startMonitoring()
    }
    
    deinit {
        timer?.invalidate()
    }
    
    public func startMonitoring() {
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 0.75, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            Task { @MainActor in
                self.checkClipboard()
            }
        }
        timer?.tolerance = 0.1
    }
    
    public func stopMonitoring() {
        timer?.invalidate()
        timer = nil
    }
    
    private func checkClipboard() {
        let pasteboard = NSPasteboard.general
        let currentChangeCount = pasteboard.changeCount
        
        guard currentChangeCount != lastChangeCount else { return }
        lastChangeCount = currentChangeCount
        
        guard let copiedString = pasteboard.string(forType: .string),
              !copiedString.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return
        }
        
        // Avoid adding duplicate if it's already the most recent item
        if let first = items.first, first.text == copiedString {
            return
        }
        
        // Remove existing identical item if present elsewhere in list
        items.removeAll(where: { $0.text == copiedString })
        
        let newItem = ClipboardItem(text: copiedString)
        items.insert(newItem, at: 0)
        
        if items.count > maxItems {
            items = Array(items.prefix(maxItems))
        }
    }
    
    public func copyToClipboard(text: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
        self.lastChangeCount = pasteboard.changeCount
        
        // Move or re-insert to top
        items.removeAll(where: { $0.text == text })
        let updatedItem = ClipboardItem(text: text)
        items.insert(updatedItem, at: 0)
    }
    
    public func removeItem(id: UUID) {
        items.removeAll(where: { $0.id == id })
    }
    
    public func clearAll() {
        items.removeAll()
    }
}
