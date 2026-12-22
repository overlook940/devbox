import Foundation

enum UrlEncodingMode: String, CaseIterable, Identifiable {
    case component = "完整参数编码"
    case queryAllowed = "仅编码特殊字符"

    var id: String { rawValue }
}

struct UrlQueryParameter: Identifiable, Equatable {
    let id = UUID()
    let key: String
    let value: String
}

enum UrlProcessor {
    static func containsPercentEncoding(_ text: String) -> Bool {
        text.range(of: "%[0-9A-Fa-f]{2}", options: .regularExpression) != nil
    }

    static func encode(_ text: String, mode: UrlEncodingMode) -> String {
        switch mode {
        case .component:
            // RFC 3986 unreserved characters: ALPHA / DIGIT / "-" / "." / "_" / "~"
            var allowed = CharacterSet.alphanumerics
            allowed.insert(charactersIn: "-._~")
            return text.addingPercentEncoding(withAllowedCharacters: allowed) ?? text
        case .queryAllowed:
            return text.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? text
        }
    }

    static func decode(_ text: String) -> String {
        text.removingPercentEncoding ?? text
    }

    static func parseQueryParameters(from text: String) -> [UrlQueryParameter] {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        if let components = URLComponents(string: trimmed), let items = components.queryItems, !items.isEmpty {
            return items.map { UrlQueryParameter(key: $0.name, value: $0.value ?? "") }
        }

        // Fallback: raw query string like "a=1&b=hello%20world"
        let queryPart: String
        if let qIdx = trimmed.firstIndex(of: "?") {
            queryPart = String(trimmed[trimmed.index(after: qIdx)...])
        } else if trimmed.contains("=") {
            queryPart = trimmed
        } else {
            return []
        }

        var dummy = URLComponents()
        dummy.percentEncodedQuery = queryPart
        if let items = dummy.queryItems, !items.isEmpty {
            return items.map { UrlQueryParameter(key: $0.name, value: $0.value ?? "") }
        }

        return queryPart
            .split(separator: "&")
            .compactMap { pair in
                let parts = pair.split(separator: "=", maxSplits: 1)
                guard let k = parts.first else { return nil }
                let rawKey = String(k)
                let rawVal = parts.count > 1 ? String(parts[1]) : ""
                return UrlQueryParameter(
                    key: rawKey.removingPercentEncoding ?? rawKey,
                    value: rawVal.removingPercentEncoding ?? rawVal
                )
            }
    }
}
