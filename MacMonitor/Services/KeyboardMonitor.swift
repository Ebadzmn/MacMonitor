//
//  KeyboardMonitor.swift
//  MacMonitor
//
//  Single-source-of-truth global keyboard event interceptor.
//  Uses system-level CGEventTap with auto-recovery and consumes keys during switching
//  so events never bleed into background applications.
//

import AppKit
import CoreGraphics

public protocol KeyboardMonitorDelegate: AnyObject {
    func keyboardMonitorDidTriggerTab(isShiftPressed: Bool)
    func keyboardMonitorDidReleaseOption()
    func keyboardMonitorDidPressEscape()
    func keyboardMonitorDidPressReturn()
    func keyboardMonitorDidPressSpace()
    func keyboardMonitorDidPressBackspace()
    func keyboardMonitorDidTypeCharacter(_ character: String)
    func keyboardMonitorDidPressArrow(direction: KeyboardArrowDirection)
    func keyboardMonitorDidPressNumber(index: Int)
}

public enum KeyboardArrowDirection {
    case up, down, left, right
}

public final class KeyboardMonitor {
    public static let shared = KeyboardMonitor()

    public weak var delegate: KeyboardMonitorDelegate?
    private(set) var isMonitoring: Bool = false

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?

    private var isOptionHeld: Bool = false
    private var isSwitcherActive: Bool = false

    private init() {}

    public static func isAccessibilityGranted() -> Bool {
        return AXIsProcessTrusted()
    }

    public static func promptAccessibilityPermission() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        AXIsProcessTrustedWithOptions(options)
    }

    public func restartMonitoring() {
        stopMonitoring()
        startMonitoring()
    }

    public func startMonitoring() {
        guard !isMonitoring else { return }

        let eventMask: CGEventMask = (1 << CGEventType.keyDown.rawValue) |
                                     (1 << CGEventType.keyUp.rawValue) |
                                     (1 << CGEventType.flagsChanged.rawValue)
        let selfPointer = Unmanaged.passUnretained(self).toOpaque()

        let tapLocations: [CGEventTapLocation] = [.cghidEventTap, .cgSessionEventTap, .cgAnnotatedSessionEventTap]

        for location in tapLocations {
            if let tap = CGEvent.tapCreate(
                tap: location,
                place: .headInsertEventTap,
                options: .defaultTap,
                eventsOfInterest: eventMask,
                callback: { (proxy, type, event, refcon) -> Unmanaged<CGEvent>? in
                    guard let refcon = refcon else { return Unmanaged.passUnretained(event) }
                    let monitor = Unmanaged<KeyboardMonitor>.fromOpaque(refcon).takeUnretainedValue()
                    return monitor.handle(event: event, type: type, proxy: proxy)
                },
                userInfo: selfPointer
            ) {
                self.eventTap = tap
                self.runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
                if let source = runLoopSource {
                    CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
                    CGEvent.tapEnable(tap: tap, enable: true)
                    isMonitoring = true
                    print("KeyboardMonitor: Successfully started CGEventTap at location \(location).")
                    return
                }
            }
        }
    }

    public func stopMonitoring() {
        guard isMonitoring else { return }

        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
        }
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }
        eventTap = nil
        runLoopSource = nil

        isMonitoring = false
        isSwitcherActive = false
        isOptionHeld = false
    }

    public func setSwitcherActive(_ active: Bool) {
        self.isSwitcherActive = active
        if !active {
            self.isOptionHeld = false
        }
    }

    private func handle(event: CGEvent, type: CGEventType, proxy: CGEventTapProxy) -> Unmanaged<CGEvent>? {
        // Auto-recover tap if disabled by system timeout
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap = eventTap {
                CGEvent.tapEnable(tap: tap, enable: true)
            }
            return Unmanaged.passUnretained(event)
        }

        let flags = event.flags
        let isOptionPressed = flags.contains(.maskAlternate)
        let isShiftPressed = flags.contains(.maskShift)
        let keyCode = event.getIntegerValueField(.keyboardEventKeycode)

        // 1. Handle Modifier Flags Changed (Option Key State)
        if type == .flagsChanged {
            if isOptionPressed {
                isOptionHeld = true
            } else {
                // Option key released
                if isOptionHeld {
                    isOptionHeld = false
                    if isSwitcherActive {
                        DispatchQueue.main.async {
                            self.delegate?.keyboardMonitorDidReleaseOption()
                        }
                        return nil
                    }
                }
            }
            return Unmanaged.passUnretained(event)
        }

        // 2. Handle KeyDown Events
        if type == .keyDown {
            // Initial Trigger: ⌥ + Tab (or ⌥ + Shift + Tab)
            if isOptionPressed && keyCode == 48 {
                isSwitcherActive = true
                isOptionHeld = true
                DispatchQueue.main.async {
                    self.delegate?.keyboardMonitorDidTriggerTab(isShiftPressed: isShiftPressed)
                }
                return nil // Consume event
            }

            // While Switcher is Active: Intercept all navigation keys
            if isSwitcherActive {
                switch keyCode {
                case 48: // Tab
                    DispatchQueue.main.async {
                        self.delegate?.keyboardMonitorDidTriggerTab(isShiftPressed: isShiftPressed)
                    }
                    return nil

                case 36, 76: // Return / Enter
                    DispatchQueue.main.async {
                        self.delegate?.keyboardMonitorDidPressReturn()
                    }
                    return nil

                case 49: // Space
                    DispatchQueue.main.async {
                        self.delegate?.keyboardMonitorDidPressSpace()
                    }
                    return nil

                case 53: // Escape
                    DispatchQueue.main.async {
                        self.delegate?.keyboardMonitorDidPressEscape()
                    }
                    return nil

                case 51: // Delete / Backspace
                    DispatchQueue.main.async {
                        self.delegate?.keyboardMonitorDidPressBackspace()
                    }
                    return nil

                case 126: // Up Arrow
                    DispatchQueue.main.async {
                        self.delegate?.keyboardMonitorDidPressArrow(direction: .up)
                    }
                    return nil

                case 125: // Down Arrow
                    DispatchQueue.main.async {
                        self.delegate?.keyboardMonitorDidPressArrow(direction: .down)
                    }
                    return nil

                case 123: // Left Arrow
                    DispatchQueue.main.async {
                        self.delegate?.keyboardMonitorDidPressArrow(direction: .left)
                    }
                    return nil

                case 124: // Right Arrow
                    DispatchQueue.main.async {
                        self.delegate?.keyboardMonitorDidPressArrow(direction: .right)
                    }
                    return nil

                default:
                    // Extract printable unicode characters to allow direct typing in search bar!
                    var length: Int = 0
                    var chars = [UniChar](repeating: 0, count: 4)
                    event.keyboardGetUnicodeString(maxStringLength: 4, actualStringLength: &length, unicodeString: &chars)
                    if length > 0 {
                        let typedStr = String(utf16CodeUnits: chars, count: length)
                        if let firstScalar = typedStr.unicodeScalars.first, !CharacterSet.controlCharacters.contains(firstScalar) {
                            DispatchQueue.main.async {
                                self.delegate?.keyboardMonitorDidTypeCharacter(typedStr)
                            }
                            return nil
                        }
                    }
                }
            }
        }

        return Unmanaged.passUnretained(event)
    }
}
