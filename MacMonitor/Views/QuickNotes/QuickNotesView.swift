//
//  QuickNotesView.swift
//  MacMonitor
//

import SwiftUI

public struct QuickNotesView: View {
    @ObservedObject var manager = QuickNotesManager.shared
    public var onClose: (() -> Void)? = nil

    @State private var editingTitle: String = ""
    @State private var editingContent: String = ""
    @FocusState private var isContentFocused: Bool

    public init(onClose: (() -> Void)? = nil) {
        self.onClose = onClose
    }

    public var body: some View {
        HStack(alignment: .top, spacing: 0) {
            // MARK: - Expanded Note Drawer (slides in/out from left)
            if let selectedNote = manager.selectedNote {
                expandedNoteEditor(for: selectedNote)
                    .frame(width: 320, height: 480)
                    .transition(.asymmetric(
                        insertion: .move(edge: .leading).combined(with: .opacity),
                        removal: .move(edge: .leading).combined(with: .opacity)
                    ))
            }

            // MARK: - Edge Tabs Flap Stack (The Bookmark Tabs from image)
            VStack(alignment: .leading, spacing: 6) {
                // Stack of 3-4 pastel bookmark tabs stacked gracefully top-to-bottom
                VStack(spacing: -6) {
                    ForEach(Array(manager.notes.prefix(4).enumerated()), id: \.element.id) { index, note in
                        QuickNoteEdgeTabView(
                            note: note,
                            isSelected: manager.selectedNoteId == note.id,
                            onSelect: {
                                handleTabClick(note)
                            }
                        )
                        .zIndex(Double(4 - index))
                    }
                }

                Spacer()
                    .frame(height: 14)

                // Floating Action Buttons (from user reference image: + and sparkle)
                VStack(spacing: 8) {
                    // + Button (New Note)
                    Button(action: createNewNoteTab) {
                        Circle()
                            .fill(Color(hex: "#E5E7EB") ?? .white)
                            .frame(width: 26, height: 26)
                            .overlay(
                                Image(systemName: "plus")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(.black.opacity(0.85))
                            )
                            .shadow(color: Color.black.opacity(0.18), radius: 3, x: 1, y: 2)
                    }
                    .buttonStyle(.plain)
                    .help("Create New Note")

                    // Sparkle Button (AI / Quick Format)
                    Button(action: handleSparkleAction) {
                        Circle()
                            .fill(Color(hex: "#E5E7EB") ?? .white)
                            .frame(width: 26, height: 26)
                            .overlay(
                                Image(systemName: "sparkles")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundColor(.black.opacity(0.85))
                            )
                            .shadow(color: Color.black.opacity(0.18), radius: 3, x: 1, y: 2)
                    }
                    .buttonStyle(.plain)
                    .help("Smart Tools / Pin")
                }
                .padding(.leading, 3)
            }
            .padding(.vertical, 8)
        }
        .animation(.spring(response: 0.32, dampingFraction: 0.82), value: manager.selectedNoteId)
    }

    // MARK: - Expanded Note Card / Editor

    private func expandedNoteEditor(for note: QuickNote) -> some View {
        ZStack {
            // Glassmorphic background matched to note pastel color
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.12, green: 0.14, blue: 0.18).opacity(0.95),
                            Color(red: 0.08, green: 0.09, blue: 0.12).opacity(0.98)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(note.displayColor.opacity(0.5), lineWidth: 1.2)
                )
                .shadow(color: Color.black.opacity(0.45), radius: 20, x: 6, y: 6)

            VStack(spacing: 0) {
                // Header Bar with note color accent
                HStack(spacing: 8) {
                    Circle()
                        .fill(note.displayColor)
                        .frame(width: 10, height: 10)
                        .shadow(color: note.displayColor.opacity(0.8), radius: 4, x: 0, y: 0)

                    TextField("Note Title", text: $editingTitle)
                        .textFieldStyle(.plain)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .onChange(of: editingTitle) { _ in
                            autoSave()
                        }

                    Spacer()

                    // Close / Fold back to tab
                    Button(action: {
                        withAnimation {
                            manager.selectedNoteId = nil
                        }
                    }) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(.white.opacity(0.6))
                            .frame(width: 24, height: 24)
                            .background(Circle().fill(Color.white.opacity(0.08)))
                    }
                    .buttonStyle(.plain)
                    .help("Fold into edge tab")

                    // Delete Note
                    Button(action: {
                        withAnimation {
                            manager.deleteNote(id: note.id)
                        }
                    }) {
                        Image(systemName: "trash")
                            .font(.system(size: 11))
                            .foregroundColor(.red.opacity(0.8))
                            .frame(width: 24, height: 24)
                            .background(Circle().fill(Color.white.opacity(0.08)))
                    }
                    .buttonStyle(.plain)
                    .help("Delete Note")
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)

                Divider()
                    .background(Color.white.opacity(0.08))

                // Pastel Color Switcher
                HStack(spacing: 8) {
                    ForEach(QuickNotesManager.availableColors, id: \.self) { colorHex in
                        Circle()
                            .fill(Color(hex: colorHex) ?? .blue)
                            .frame(width: 14, height: 14)
                            .overlay(
                                Circle()
                                    .stroke(Color.white, lineWidth: note.colorHex == colorHex ? 2 : 0)
                            )
                            .onTapGesture {
                                withAnimation {
                                    manager.updateNote(
                                        id: note.id,
                                        title: editingTitle,
                                        content: editingContent,
                                        colorHex: colorHex
                                    )
                                }
                            }
                    }
                    Spacer()

                    if note.isPinned {
                        Image(systemName: "pin.fill")
                            .font(.system(size: 10))
                            .foregroundColor(.orange)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(Color.white.opacity(0.02))

                Divider()
                    .background(Color.white.opacity(0.06))

                // Rich Text Content Editor
                ZStack(alignment: .topLeading) {
                    if editingContent.isEmpty {
                        Text("Write your quick thoughts or scratch notes here...")
                            .font(.system(size: 13))
                            .foregroundColor(.white.opacity(0.3))
                            .padding(.top, 10)
                            .padding(.leading, 18)
                    }

                    TextEditor(text: $editingContent)
                        .font(.system(size: 13, weight: .regular))
                        .foregroundColor(.white)
                        .scrollContentBackground(.hidden)
                        .focused($isContentFocused)
                        .padding(.horizontal, 14)
                        .padding(.top, 6)
                        .onChange(of: editingContent) { _ in
                            autoSave()
                        }
                }
                .frame(maxHeight: .infinity)

                // Footer Counter & Auto-save Status
                HStack {
                    Text("\(editingContent.count) chars • \(wordCount(editingContent)) words")
                        .font(.system(size: 10))
                        .foregroundColor(.white.opacity(0.4))
                    Spacer()
                    Text("Auto-saved")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.green.opacity(0.8))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(Color.black.opacity(0.2))
            }
        }
        .id(note.id)
        .onAppear {
            self.editingTitle = note.title
            self.editingContent = note.content
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                self.isContentFocused = true
            }
        }
    }

    // MARK: - Actions

    private func handleTabClick(_ note: QuickNote) {
        if manager.selectedNoteId == note.id {
            // Toggle off / fold back
            withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
                manager.selectedNoteId = nil
            }
        } else {
            // Expand this note
            self.editingTitle = note.title
            self.editingContent = note.content
            withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                manager.selectedNoteId = note.id
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                self.isContentFocused = true
            }
        }
    }

    private func createNewNoteTab() {
        let note = manager.createNote(title: "NEW NOTE", content: "")
        self.editingTitle = note.title
        self.editingContent = note.content
        withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
            manager.selectedNoteId = note.id
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.isContentFocused = true
        }
    }

    private func handleSparkleAction() {
        if let current = manager.selectedNote {
            manager.togglePin(for: current.id)
        } else if let first = manager.notes.first {
            handleTabClick(first)
        }
    }

    private func autoSave() {
        guard let currentId = manager.selectedNoteId else { return }
        manager.updateNote(id: currentId, title: editingTitle, content: editingContent)
    }

    private func wordCount(_ str: String) -> Int {
        let components = str.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }
        return components.count
    }
}
