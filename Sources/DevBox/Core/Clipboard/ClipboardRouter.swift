import AppKit
import Foundation

final class ClipboardRouter {
    static let shared = ClipboardRouter()

    private var lastInspectedChangeCount: Int = -1

    struct MatchResult {
        let tool: any DevTool
        let priority: Int
        let summary: String
    }

    func detectBestMatch(for text: String, registry: ToolRegistry = .shared) -> MatchResult? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.count <= 200_000 else { return nil }

        var bestTool: (any DevTool)?
        var bestPriority = 0

        for tool in registry.tools {
            let score = tool.matchPriority(for: trimmed)
            if score > bestPriority {
                bestPriority = score
                bestTool = tool
            }
        }

        guard let matched = bestTool, bestPriority > 0 else { return nil }
        return MatchResult(
            tool: matched,
            priority: bestPriority,
            summary: Self.summarize(text: trimmed, forToolId: matched.id)
        )
    }

    @MainActor
    func inspectClipboard(appState: AppState, force: Bool = false) {
        let pasteboard = NSPasteboard.general
        let currentCount = pasteboard.changeCount
        guard force || currentCount != lastInspectedChangeCount else { return }
        lastInspectedChangeCount = currentCount

        guard let raw = pasteboard.string(forType: .string) else {
            appState.clipboardSuggestion = nil
            return
        }

        guard let match = detectBestMatch(for: raw) else {
            appState.clipboardSuggestion = nil
            return
        }

        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let suggestion = ClipboardSuggestion(
            toolId: match.tool.id,
            toolName: match.tool.name,
            summary: match.summary,
            rawText: trimmed
        )
        appState.clipboardSuggestion = suggestion

        if appState.autoRouteClipboard {
            appState.setPendingInput(trimmed, for: match.tool.id, switchTool: true)
        }
    }

    private static func summarize(text: String, forToolId toolId: String) -> String {
        let preview = text.prefix(24).replacingOccurrences(of: "\n", with: " ")
        switch toolId {
        case "timestamp":
            if text.count == 10, text.allSatisfy(\.isNumber) {
                return "已检测到 10 位时间戳 \(preview)"
            } else if text.count == 13, text.allSatisfy(\.isNumber) {
                return "已检测到 13 位毫秒时间戳 \(preview)"
            } else {
                return "已检测到日期时间 \(preview)"
            }
        case "json":
            return "已检测到 JSON 数据 (\(text.count) 字符)"
        case "url":
            return "已检测到 URL 编码文本"
        case "base64":
            return "已检测到 Base64 文本"
        default:
            return "已检测到文本内容 \(preview)"
        }
    }
}
