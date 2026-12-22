import Foundation

final class ToolRegistry {
    static let shared = ToolRegistry()

    let tools: [any DevTool]

    init(tools: [any DevTool] = [
        TimestampTool(),
        JsonFormatterTool(),
        UrlCodecTool(),
        TranslatorTool(),
        Base64Tool(),
        UuidHashTool()
    ]) {
        self.tools = tools
    }

    func tool(for id: String) -> (any DevTool)? {
        tools.first { $0.id == id }
    }

    func filteredTools(query: String) -> [any DevTool] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmed.isEmpty else { return tools }
        return tools.filter { tool in
            if tool.name.lowercased().contains(trimmed) { return true }
            if tool.subtitle.lowercased().contains(trimmed) { return true }
            return tool.keywords.contains { $0.lowercased().contains(trimmed) }
        }
    }
}
