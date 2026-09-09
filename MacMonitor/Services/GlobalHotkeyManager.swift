//
//  GlobalHotkeyManager.swift
//  MacMonitor
//

import AppKit
import Carbon

public final class GlobalHotkeyManager {
    public static let shared = GlobalHotkeyManager()

    private var hotKeyRefTab: EventHotKeyRef?
    private var hotKeyRefShiftTab: EventHotKeyRef?
    private var hotKeyRefQuickNote: EventHotKeyRef?
    private var eventHandler: EventHandlerRef?

    private init() {}

    public func setupGlobalHotkeys() {
        unregisterHotkeys()

        // Carbon global event handler registered on GetEventDispatcherTarget
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))

        let status = InstallEventHandler(
            GetEventDispatcherTarget(),
            { (nextHandler, theEvent, userData) -> OSStatus in
                var hotKeyID = EventHotKeyID()
                let status = GetEventParameter(
                    theEvent,
                    EventParamName(kEventParamDirectObject),
                    EventParamName(typeEventHotKeyID),
                    nil,
                    MemoryLayout<EventHotKeyID>.size,
                    nil,
                    &hotKeyID
                )

                if status == noErr {
                    DispatchQueue.main.async {
                        if hotKeyID.id == 3 {
                            QuickNoteWindowController.shared.toggle()
                        } else {
                            AltTabSearchManager.shared.toggle()
                        }
                    }
                }
                return noErr
            },
            1,
            &eventType,
            nil,
            &eventHandler
        )

        if status != noErr {
            print("GlobalHotkeyManager: Failed to install Carbon event handler: \(status)")
        }

        // Register Option + Tab (Hotkey ID: 1)
        let tabKeyCode = UInt32(kVK_Tab) // 48
        let optionModifier = UInt32(optionKey) // 0x0800
        var hotKeyIDTab = EventHotKeyID(signature: OSType(1001), id: 1)

        let _ = RegisterEventHotKey(
            tabKeyCode,
            optionModifier,
            hotKeyIDTab,
            GetEventDispatcherTarget(),
            0,
            &hotKeyRefTab
        )

        // Register Option + Shift + Tab (Hotkey ID: 2)
        let optionShiftModifiers = UInt32(optionKey | shiftKey) // 0x0a00
        var hotKeyIDShiftTab = EventHotKeyID(signature: OSType(1002), id: 2)

        let _ = RegisterEventHotKey(
            tabKeyCode,
            optionShiftModifiers,
            hotKeyIDShiftTab,
            GetEventDispatcherTarget(),
            0,
            &hotKeyRefShiftTab
        )

        // Register Option + N (Hotkey ID: 3) for Quick Notes
        let nKeyCode = UInt32(kVK_ANSI_N) // 45
        var hotKeyIDQuickNote = EventHotKeyID(signature: OSType(1003), id: 3)

        let _ = RegisterEventHotKey(
            nKeyCode,
            optionModifier,
            hotKeyIDQuickNote,
            GetEventDispatcherTarget(),
            0,
            &hotKeyRefQuickNote
        )
    }

    public func unregisterHotkeys() {
        if let ref = hotKeyRefTab {
            UnregisterEventHotKey(ref)
            hotKeyRefTab = nil
        }
        if let ref = hotKeyRefShiftTab {
            UnregisterEventHotKey(ref)
            hotKeyRefShiftTab = nil
        }
        if let ref = hotKeyRefQuickNote {
            UnregisterEventHotKey(ref)
            hotKeyRefQuickNote = nil
        }
        if let handler = eventHandler {
            RemoveEventHandler(handler)
            eventHandler = nil
        }
    }
}
