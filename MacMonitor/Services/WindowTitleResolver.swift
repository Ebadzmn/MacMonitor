//
//  WindowTitleResolver.swift
//  MacMonitor
//

import Foundation

public struct ParsedWindowInfo {
    public let projectName: String
    public let subtitle: String
    public let cleanTitle: String

    public init(projectName: String, subtitle: String = "", cleanTitle: String) {
        self.projectName = projectName
        self.subtitle = subtitle
        self.cleanTitle = cleanTitle
    }
}

public final class WindowTitleResolver {
    public static let shared = WindowTitleResolver()

    private init() {}

    /// Intelligently resolves raw window titles into clean project names and subtitles
    public func resolve(title: String, appName: String, bundleID: String?) -> ParsedWindowInfo {
        let raw = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !raw.isEmpty else {
            return ParsedWindowInfo(projectName: appName, subtitle: "Window", cleanTitle: appName)
        }

        let lowBundle = (bundleID ?? "").lowercased()
        let lowApp = appName.lowercased()

        // 1. Xcode
        if lowBundle.contains("xcode") || lowApp == "xcode" {
            return parseXcodeTitle(raw, appName: appName)
        }

        // 2. VS Code, Cursor, Antigravity, Electron code editors
        if lowBundle.contains("vscode") || lowBundle.contains("cursor") || lowBundle.contains("antigravity") ||
           lowBundle.contains("visualstudio") || lowApp.contains("code") || lowApp.contains("cursor") {
            return parseVSCodeTitle(raw, appName: appName)
        }

        // 3. JetBrains IDEs (IntelliJ, Android Studio, PyCharm, WebStorm)
        if lowBundle.contains("jetbrains") || lowBundle.contains("android.studio") || lowApp.contains("studio") {
            return parseJetBrainsTitle(raw, appName: appName)
        }

        // 4. Web Browsers (Brave, Chrome, Safari, Arc, Edge, Firefox)
        if lowBundle.contains("brave") || lowBundle.contains("chrome") || lowBundle.contains("safari") ||
           lowBundle.contains("arc") || lowBundle.contains("firefox") || lowBundle.contains("edge") {
            return parseBrowserTitle(raw, appName: appName)
        }

        // 5. Terminal / iTerm2
        if lowBundle.contains("terminal") || lowBundle.contains("iterm") || lowApp.contains("terminal") {
            return parseTerminalTitle(raw, appName: appName)
        }

        // 6. Finder
        if lowBundle == "com.apple.finder" || lowApp == "finder" {
            return ParsedWindowInfo(projectName: raw, subtitle: "Folder", cleanTitle: raw)
        }

        // 7. Generic separator parsing ("—", "-", "|", ":")
        return parseGenericTitle(raw, appName: appName)
    }

    // MARK: - Private Parsers

    private func parseXcodeTitle(_ raw: String, appName: String) -> ParsedWindowInfo {
        var clean = raw
        if clean.contains(" — ") {
            let parts = clean.components(separatedBy: " — ")
            if parts.count >= 2 {
                let project = parts[0].trimmingCharacters(in: .whitespaces)
                let file = parts[1...].joined(separator: " — ").trimmingCharacters(in: .whitespaces)
                return ParsedWindowInfo(projectName: project, subtitle: file, cleanTitle: raw)
            }
        }

        if clean.hasSuffix(".xcodeproj") {
            let name = clean.replacingOccurrences(of: ".xcodeproj", with: "")
            return ParsedWindowInfo(projectName: name, subtitle: "Xcode Project", cleanTitle: raw)
        }
        if clean.hasSuffix(".xcworkspace") {
            let name = clean.replacingOccurrences(of: ".xcworkspace", with: "")
            return ParsedWindowInfo(projectName: name, subtitle: "Xcode Workspace", cleanTitle: raw)
        }

        return ParsedWindowInfo(projectName: raw, subtitle: "Xcode Project", cleanTitle: raw)
    }

    private func parseVSCodeTitle(_ raw: String, appName: String) -> ParsedWindowInfo {
        var clean = raw
        let suffixes = [" - Visual Studio Code", " — Visual Studio Code", " - Code", " — Code", " - Cursor", " — Cursor", " - Antigravity", " — Antigravity"]
        for s in suffixes {
            if clean.hasSuffix(s) {
                clean = String(clean.dropLast(s.count))
            }
        }

        if clean.contains(" — ") {
            let parts = clean.components(separatedBy: " — ")
            if parts.count >= 2 {
                let p1 = parts[0].trimmingCharacters(in: .whitespaces)
                let p2 = parts[1].trimmingCharacters(in: .whitespaces)

                if p1.contains(".") && !p2.contains(".") {
                    return ParsedWindowInfo(projectName: p2, subtitle: p1, cleanTitle: raw)
                } else {
                    return ParsedWindowInfo(projectName: p1, subtitle: p2, cleanTitle: raw)
                }
            }
        }

        if clean.contains(" - ") {
            let parts = clean.components(separatedBy: " - ")
            if parts.count >= 2 {
                return ParsedWindowInfo(projectName: parts[0].trimmingCharacters(in: .whitespaces), subtitle: parts[1].trimmingCharacters(in: .whitespaces), cleanTitle: raw)
            }
        }

        return ParsedWindowInfo(projectName: clean, subtitle: appName, cleanTitle: raw)
    }

    private func parseJetBrainsTitle(_ raw: String, appName: String) -> ParsedWindowInfo {
        var clean = raw
        if let bracketRange = clean.range(of: "\\[.*?\\]", options: .regularExpression) {
            let projectName = clean[..<bracketRange.lowerBound].trimmingCharacters(in: .whitespaces)
            if !projectName.isEmpty {
                return ParsedWindowInfo(projectName: projectName, subtitle: appName, cleanTitle: raw)
            }
        }
        return parseGenericTitle(clean, appName: appName)
    }

    private func parseBrowserTitle(_ raw: String, appName: String) -> ParsedWindowInfo {
        var clean = raw
        let suffixes = [" - Brave", " — Brave", " - Google Chrome", " — Google Chrome", " - Safari", " — Safari", " - Arc", " — Arc", " - Firefox", " — Firefox"]
        for s in suffixes {
            if clean.hasSuffix(s) {
                clean = String(clean.dropLast(s.count))
            }
        }

        if clean.contains(" - ") {
            let parts = clean.components(separatedBy: " - ")
            return ParsedWindowInfo(projectName: parts[0].trimmingCharacters(in: .whitespaces), subtitle: parts[1...].joined(separator: " - ").trimmingCharacters(in: .whitespaces), cleanTitle: clean)
        }

        return ParsedWindowInfo(projectName: clean, subtitle: appName, cleanTitle: clean)
    }

    private func parseTerminalTitle(_ raw: String, appName: String) -> ParsedWindowInfo {
        var clean = raw
        if clean.contains(":") {
            let parts = clean.components(separatedBy: ":")
            if parts.count >= 2 {
                let pathOrDir = parts[1].trimmingCharacters(in: .whitespaces)
                let lastFolder = (pathOrDir as NSString).lastPathComponent
                return ParsedWindowInfo(projectName: lastFolder.isEmpty ? pathOrDir : lastFolder, subtitle: pathOrDir, cleanTitle: raw)
            }
        }
        return ParsedWindowInfo(projectName: clean, subtitle: "Terminal Session", cleanTitle: raw)
    }

    private func parseGenericTitle(_ raw: String, appName: String) -> ParsedWindowInfo {
        if raw.contains(" — ") {
            let parts = raw.components(separatedBy: " — ")
            return ParsedWindowInfo(projectName: parts[0].trimmingCharacters(in: .whitespaces), subtitle: parts[1...].joined(separator: " — ").trimmingCharacters(in: .whitespaces), cleanTitle: raw)
        }
        if raw.contains(" - ") {
            let parts = raw.components(separatedBy: " - ")
            return ParsedWindowInfo(projectName: parts[0].trimmingCharacters(in: .whitespaces), subtitle: parts[1...].joined(separator: " - ").trimmingCharacters(in: .whitespaces), cleanTitle: raw)
        }
        return ParsedWindowInfo(projectName: raw, subtitle: appName, cleanTitle: raw)
    }
}
