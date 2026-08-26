//
//  ApplicationIconCache.swift
//  MacMonitor
//

import AppKit
import UniformTypeIdentifiers

public final class ApplicationIconCache {
    public static let shared = ApplicationIconCache()

    private var cache = NSCache<NSString, NSImage>()
    private let queue = DispatchQueue(label: "com.macmonitor.iconcache", qos: .userInitiated)
    private let defaultGenericIcon: NSImage

    private init() {
        cache.countLimit = 200
        self.defaultGenericIcon = NSWorkspace.shared.icon(for: UTType.application)
    }

    public func icon(for app: NSRunningApplication) -> NSImage {
        let key = cacheKey(for: app) as NSString
        if let cached = cache.object(forKey: key) {
            return cached
        }

        let iconImage: NSImage
        if let appIcon = app.icon {
            iconImage = appIcon
        } else if let bundleURL = app.bundleURL, FileManager.default.fileExists(atPath: bundleURL.path) {
            iconImage = NSWorkspace.shared.icon(forFile: bundleURL.path)
        } else {
            iconImage = defaultGenericIcon
        }

        // Standardize image size for optimal rendering
        iconImage.size = NSSize(width: 128, height: 128)
        cache.setObject(iconImage, forKey: key)
        return iconImage
    }

    public func clearCache() {
        cache.removeAllObjects()
    }

    private func cacheKey(for app: NSRunningApplication) -> String {
        if let bundleID = app.bundleIdentifier {
            return bundleID
        }
        return "pid-\(app.processIdentifier)"
    }
}
