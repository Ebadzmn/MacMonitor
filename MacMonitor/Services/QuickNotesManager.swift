//
//  QuickNotesManager.swift
//  MacMonitor
//

import Foundation
import Combine
import SwiftUI

public final class QuickNotesManager: ObservableObject {
    public static let shared = QuickNotesManager()

    @Published public var notes: [QuickNote] = []
    @Published public var selectedNoteId: UUID? = nil

    private let userDefaultsKey = "MacMonitor_QuickNotes_Storage"

    public static let availableColors: [String] = [
        "#93C5FD", // Pastel Blue (Feedbacks)
        "#FDE68A", // Pastel Yellow (Receiving Bank)
        "#DDD6FE", // Pastel Lavender (New Note)
        "#C4B5FD", // Pastel Purple (CoconutStudio)
        "#A7F3D0", // Pastel Mint
        "#FBCFE8"  // Pastel Pink
    ]

    private init() {
        loadNotes()
        if notes.isEmpty {
            createSampleNotes()
        }
    }

    public var selectedNote: QuickNote? {
        guard let id = selectedNoteId else { return nil }
        return notes.first(where: { $0.id == id })
    }

    // MARK: - CRUD Actions

    @discardableResult
    public func createNote(title: String = "", content: String = "") -> QuickNote {
        let randomColor = Self.availableColors.randomElement() ?? "#3B82F6"
        let newNote = QuickNote(
            id: UUID(),
            title: title,
            content: content,
            updatedAt: Date(),
            colorHex: randomColor,
            isPinned: false
        )
        notes.insert(newNote, at: 0)
        selectedNoteId = newNote.id
        saveNotes()
        return newNote
    }

    public func updateNote(id: UUID, title: String, content: String, colorHex: String? = nil, isPinned: Bool? = nil) {
        guard let index = notes.firstIndex(where: { $0.id == id }) else { return }
        var updated = notes[index]
        updated.title = title
        updated.content = content
        updated.updatedAt = Date()
        if let colorHex = colorHex {
            updated.colorHex = colorHex
        }
        if let isPinned = isPinned {
            updated.isPinned = isPinned
        }
        notes[index] = updated

        // Keep pinned notes at top, otherwise sorted by updatedAt
        sortNotes()
        saveNotes()
    }

    public func deleteNote(id: UUID) {
        notes.removeAll(where: { $0.id == id })
        if selectedNoteId == id {
            selectedNoteId = nil
        }
        saveNotes()
    }

    public func togglePin(for id: UUID) {
        guard let index = notes.firstIndex(where: { $0.id == id }) else { return }
        notes[index].isPinned.toggle()
        sortNotes()
        saveNotes()
    }

    // MARK: - Persistence

    private func sortNotes() {
        notes.sort {
            if $0.isPinned != $1.isPinned {
                return $0.isPinned && !$1.isPinned
            }
            return $0.updatedAt > $1.updatedAt
        }
    }

    private func saveNotes() {
        do {
            let data = try JSONEncoder().encode(notes)
            UserDefaults.standard.set(data, forKey: userDefaultsKey)
        } catch {
            print("QuickNotesManager: Failed to save notes: \(error)")
        }
    }

    private func loadNotes() {
        guard let data = UserDefaults.standard.data(forKey: userDefaultsKey) else { return }
        do {
            let loaded = try JSONDecoder().decode([QuickNote].self, from: data)
            self.notes = loaded
            sortNotes()
        } catch {
            print("QuickNotesManager: Failed to load notes: \(error)")
        }
    }

    private func createSampleNotes() {
        let sample1 = QuickNote(
            id: UUID(),
            title: "Feedbacks",
            content: "• Polish the floating tabs UI\n• Support multiple monitor edge pinning\n• Add Markdown shortcut support",
            updatedAt: Date().addingTimeInterval(-3600 * 2),
            colorHex: "#93C5FD", // Pastel Blue
            isPinned: true
        )
        let sample2 = QuickNote(
            id: UUID(),
            title: "Receiving Bank",
            content: "Account details and transaction notes for upcoming client payout.",
            updatedAt: Date().addingTimeInterval(-3600 * 10),
            colorHex: "#FDE68A", // Pastel Sand Yellow
            isPinned: false
        )
        let sample3 = QuickNote(
            id: UUID(),
            title: "New Note",
            content: "Scratchpad for temporary thoughts, links and clipboard items.",
            updatedAt: Date().addingTimeInterval(-3600 * 24),
            colorHex: "#DDD6FE", // Pastel Lavender
            isPinned: false
        )
        let sample4 = QuickNote(
            id: UUID(),
            title: "CoconutStudio",
            content: "Creative brand guidelines and visual design specs.",
            updatedAt: Date().addingTimeInterval(-3600 * 48),
            colorHex: "#C4B5FD", // Pastel Violet
            isPinned: false
        )
        self.notes = [sample1, sample2, sample3, sample4]
        saveNotes()
    }
}
