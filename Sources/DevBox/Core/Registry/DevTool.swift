import SwiftUI

struct ToolContext {
    let appState: AppState
}

protocol DevTool: Identifiable {
    var id: String { get }
    var name: String { get }
    var subtitle: String { get }
    var icon: String { get }
    var shortcutDigit: Int { get }
    var keywords: [String] { get }

    func matchPriority(for clipboardText: String) -> Int

    @MainActor
    func makeView(context: ToolContext) -> AnyView
}

struct ClipboardSuggestion: Equatable {
    let toolId: String
    let toolName: String
    let summary: String
    let rawText: String
}

@MainActor
final class AppState: ObservableObject {
    @Published var selectedToolId: String = "timestamp"
    @Published var searchQuery: String = ""
    @Published var pendingInputByTool: [String: String] = [:]
    @Published var lastOutputText: String = ""
    @Published var clipboardSuggestion: ClipboardSuggestion?
    @Published var showSettings: Bool = false
    @Published var focusSearchTrigger: Int = 0
    @Published var toastMessage: String?

    @AppStorage("autoRouteClipboard") var autoRouteClipboard: Bool = true
    @AppStorage("translationProvider") var translationProvider: String = "system"
    @AppStorage("translationEndpoint") var translationEndpoint: String = "https://api.openai.com/v1/chat/completions"
    @AppStorage("translationModel") var translationModel: String = "gpt-4o-mini"

    func consumePendingInput(for toolId: String) -> String? {
        pendingInputByTool.removeValue(forKey: toolId)
    }

    func setPendingInput(_ text: String, for toolId: String, switchTool: Bool = true) {
        pendingInputByTool[toolId] = text
        if switchTool {
            selectedToolId = toolId
        }
    }

    func showToast(_ message: String) {
        toastMessage = message
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_800_000_000)
            if self.toastMessage == message {
                self.toastMessage = nil
            }
        }
    }
}
