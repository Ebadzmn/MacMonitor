//
//  AltTabSearchManager.swift
//  MacMonitor
//
//  ViewModel powering the dedicated Alt+Tab Search Overlay.
//

import AppKit
import Combine
import SwiftUI

public final class AltTabSearchManager: ObservableObject {
    public static let shared = AltTabSearchManager()

    @Published public var isPresented: Bool = false
    @Published public var searchQuery: String = "" {
        didSet {
            performSearch()
        }
    }
    @Published public var results: [RecentProjectItem] = []
    @Published public var selectedIndex: Int = 0

    private var cancellables = Set<AnyCancellable>()

    private init() {}

    public var selectedItem: RecentProjectItem? {
        guard !results.isEmpty, selectedIndex >= 0, selectedIndex < results.count else { return nil }
        return results[selectedIndex]
    }

    public func toggle() {
        if isPresented {
            hide()
        } else {
            show()
        }
    }

    public func show() {
        self.searchQuery = ""
        self.results = []
        self.selectedIndex = 0
        self.isPresented = true
        AltTabOverlayWindowController.shared.showWindow(manager: self)
    }

    public func hide() {
        self.isPresented = false
        AltTabOverlayWindowController.shared.hideWindow()
    }

    public func performSearch() {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        if query.isEmpty {
            self.results = []
            self.selectedIndex = 0
            return
        }

        let items = AppRecentItemsRegistry.shared.search(query: query, limit: 30)
        self.results = items
        self.selectedIndex = 0
    }

    public func selectNext() {
        guard !results.isEmpty else { return }
        selectedIndex = (selectedIndex + 1) % results.count
    }

    public func selectPrevious() {
        guard !results.isEmpty else { return }
        selectedIndex = (selectedIndex - 1 + results.count) % results.count
    }

    public func selectIndex(_ index: Int) {
        guard !results.isEmpty, index >= 0, index < results.count else { return }
        selectedIndex = index
    }

    public func confirmSelection() {
        guard let item = selectedItem else { return }
        hide()
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            AppRecentItemsRegistry.shared.openItem(item)
        }
    }

    public func openItemDirectly(_ item: RecentProjectItem) {
        hide()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            AppRecentItemsRegistry.shared.openItem(item)
        }
    }
}
