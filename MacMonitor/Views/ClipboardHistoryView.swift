//
//  ClipboardHistoryView.swift
//  MacMonitor
//

import SwiftUI

public struct ClipboardHistoryView: View {
    @ObservedObject var clipboardMonitor: ClipboardMonitor
    public var onClose: (() -> Void)? = nil
    @State private var searchText = ""
    @State private var copiedItemId: UUID? = nil
    
    private var filteredItems: [ClipboardItem] {
        if searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return clipboardMonitor.items
        } else {
            return clipboardMonitor.items.filter { $0.text.localizedCaseInsensitiveContains(searchText) }
        }
    }
    
    public init(clipboardMonitor: ClipboardMonitor, onClose: (() -> Void)? = nil) {
        self.clipboardMonitor = clipboardMonitor
        self.onClose = onClose
    }
    
    public var body: some View {
        VStack(spacing: 10) {
            // Header
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "doc.on.clipboard.fill")
                        .foregroundColor(.blue)
                        .font(.system(size: 14, weight: .bold))
                    Text("Clipboard History")
                        .font(.system(size: 13, weight: .bold))
                }
                
                Spacer()
                
                if !clipboardMonitor.items.isEmpty {
                    Button(action: {
                        withAnimation {
                            clipboardMonitor.clearAll()
                        }
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: "trash")
                            Text("Clear All")
                        }
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.red.opacity(0.8))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.red.opacity(0.1))
                        .cornerRadius(6)
                    }
                    .buttonStyle(.plain)
                }
                
                if let onClose = onClose {
                    Button(action: { onClose() }) {
                        Image(systemName: "xmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.white.opacity(0.5))
                            .frame(width: 24, height: 24)
                            .background(Circle().fill(Color.white.opacity(0.08)))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 10)
            
            // Search Bar
            if !clipboardMonitor.items.isEmpty {
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                        .font(.system(size: 11))
                    
                    TextField("Search clips...", text: $searchText)
                        .textFieldStyle(.plain)
                        .font(.system(size: 11))
                    
                    if !searchText.isEmpty {
                        Button(action: { searchText = "" }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.secondary)
                                .font(.system(size: 11))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(Color.primary.opacity(0.05))
                .cornerRadius(6)
                .padding(.horizontal, 12)
            }
            
            // List Content
            if clipboardMonitor.items.isEmpty {
                VStack(spacing: 8) {
                    Spacer()
                    Image(systemName: "doc.on.clipboard")
                        .font(.system(size: 32))
                        .foregroundColor(.secondary.opacity(0.4))
                    Text("No Clipboard Items Yet")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.secondary)
                    Text("Copy text anywhere on your Mac to view it here.")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary.opacity(0.7))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 20)
                    Spacer()
                }
                .frame(minHeight: 180)
            } else if filteredItems.isEmpty {
                VStack(spacing: 8) {
                    Spacer()
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 24))
                        .foregroundColor(.secondary.opacity(0.4))
                    Text("No matching items found")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                    Spacer()
                }
                .frame(minHeight: 140)
            } else {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(filteredItems) { item in
                            ClipboardRowView(
                                item: item,
                                isJustCopied: copiedItemId == item.id,
                                onCopy: {
                                    clipboardMonitor.copyToClipboard(text: item.text)
                                    withAnimation {
                                        copiedItemId = item.id
                                    }
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                                        if copiedItemId == item.id {
                                            copiedItemId = nil
                                        }
                                    }
                                },
                                onDelete: {
                                    withAnimation {
                                        clipboardMonitor.removeItem(id: item.id)
                                    }
                                }
                            )
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.bottom, 10)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}

struct ClipboardRowView: View {
    let item: ClipboardItem
    let isJustCopied: Bool
    let onCopy: () -> Void
    let onDelete: () -> Void
    
    @State private var isHovered = false
    
    private var formattedTime: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: item.timestamp, relativeTo: Date())
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top) {
                Text(item.text)
                    .font(.system(size: 11, design: .monospaced))
                    .lineLimit(3)
                    .foregroundColor(.primary)
                    .textSelection(.enabled)
                
                Spacer(minLength: 8)
                
                Button(action: onCopy) {
                    HStack(spacing: 4) {
                        Image(systemName: isJustCopied ? "checkmark" : "doc.on.doc")
                        Text(isJustCopied ? "Copied!" : "Copy")
                    }
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(isJustCopied ? .green : .white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(isJustCopied ? Color.green.opacity(0.2) : Color.blue)
                    .cornerRadius(5)
                }
                .buttonStyle(.plain)
            }
            
            HStack {
                Text("\(item.text.count) chars")
                    .font(.system(size: 9))
                    .foregroundColor(.secondary)
                
                Text("•")
                    .font(.system(size: 9))
                    .foregroundColor(.secondary)
                
                Text(formattedTime)
                    .font(.system(size: 9))
                    .foregroundColor(.secondary)
                
                Spacer()
                
                if isHovered {
                    Button(action: onDelete) {
                        Image(systemName: "xmark")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(8)
        .background(Color.primary.opacity(isHovered ? 0.08 : 0.04))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(isJustCopied ? Color.green.opacity(0.5) : Color.primary.opacity(0.05), lineWidth: 1)
        )
        .onHover { hovering in
            isHovered = hovering
        }
    }
}
