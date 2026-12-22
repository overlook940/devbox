import Foundation

enum TranslatorMode: String, CaseIterable, Identifiable {
    case translate = "中英互译"
    case naming = "变量命名建议"

    var id: String { rawValue }
}

struct NamingSuggestions: Equatable {
    let camelCase: String
    let snakeCase: String
    let pascalCase: String
    let kebabCase: String
    let constantCase: String

    static func generate(from englishPhrase: String) -> NamingSuggestions? {
        let cleaned = englishPhrase
            .replacingOccurrences(of: "[^A-Za-z0-9\\s_-]+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)

        let rawWords = cleaned
            .components(separatedBy: CharacterSet(charactersIn: " _-"))
            .filter { !$0.isEmpty }
            .map { $0.lowercased() }

        guard !rawWords.isEmpty else { return nil }

        let camel = rawWords.enumerated().map { idx, word in
            idx == 0 ? word : word.capitalized
        }.joined()
        let pascal = rawWords.map { $0.capitalized }.joined()
        let snake = rawWords.joined(separator: "_")
        let kebab = rawWords.joined(separator: "-")
        let constant = rawWords.map { $0.uppercased() }.joined(separator: "_")

        return NamingSuggestions(
            camelCase: camel,
            snakeCase: snake,
            pascalCase: pascal,
            kebabCase: kebab,
            constantCase: constant
        )
    }
}

enum TranslatorError: LocalizedError {
    case missingApiKey
    case invalidEndpoint
    case networkFailure(String)
    case invalidResponse

    var errorDescription: String? {
        switch self {
        case .missingApiKey:
            return "未配置 API Key，请点击右上角齿轮打开「偏好设置」填写密钥。"
        case .invalidEndpoint:
            return "翻译接口地址无效，请在设置中检查 Endpoint。"
        case .networkFailure(let msg):
            return "请求失败：\(msg)"
        case .invalidResponse:
            return "无法解析接口返回结果。"
        }
    }
}

enum TranslatorService {
    static func containsChinese(_ text: String) -> Bool {
        text.range(of: "\\p{Han}", options: .regularExpression) != nil
    }

    static func translateOnline(
        text: String,
        mode: TranslatorMode,
        provider: String,
        endpoint: String,
        model: String,
        apiKey: String
    ) async throws -> String {
        let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { throw TranslatorError.missingApiKey }
        guard let url = URL(string: endpoint.trimmingCharacters(in: .whitespacesAndNewlines)) else {
            throw TranslatorError.invalidEndpoint
        }

        if provider == "deepl" {
            return try await callDeepL(text: text, url: url, apiKey: key)
        } else {
            return try await callOpenAICompatible(text: text, mode: mode, url: url, model: model, apiKey: key)
        }
    }

    private static func callOpenAICompatible(
        text: String,
        mode: TranslatorMode,
        url: URL,
        model: String,
        apiKey: String
    ) async throws -> String {
        let systemPrompt: String
        switch mode {
        case .translate:
            systemPrompt = "You are a concise technical translator for software developers. If the input is Chinese, translate it to natural technical English. If it is English, translate it to concise Chinese. Return only the translation without extra explanation."
        case .naming:
            systemPrompt = "Translate the user's Chinese or English concept into a concise 2-4 word English software engineering identifier phrase (lowercase words separated by spaces, e.g. 'user session token'). Return ONLY the English words."
        }

        let body: [String: Any] = [
            "model": model.isEmpty ? "gpt-4o-mini" : model,
            "temperature": 0.2,
            "messages": [
                ["role": "system", "content": systemPrompt],
                ["role": "user", "content": text]
            ]
        ]

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        request.timeoutInterval = 20

        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            let msg = String(data: data, encoding: .utf8) ?? "HTTP \(http.statusCode)"
            throw TranslatorError.networkFailure(msg)
        }

        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = json["choices"] as? [[String: Any]],
              let first = choices.first,
              let message = first["message"] as? [String: Any],
              let content = message["content"] as? String else {
            throw TranslatorError.invalidResponse
        }

        return content.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func callDeepL(text: String, url: URL, apiKey: String) async throws -> String {
        let targetLang = containsChinese(text) ? "EN" : "ZH"
        let body: [String: Any] = [
            "text": [text],
            "target_lang": targetLang
        ]

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("DeepL-Auth-Key \(apiKey)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        request.timeoutInterval = 20

        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            let msg = String(data: data, encoding: .utf8) ?? "HTTP \(http.statusCode)"
            throw TranslatorError.networkFailure(msg)
        }

        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let translations = json["translations"] as? [[String: Any]],
              let first = translations.first,
              let translated = first["text"] as? String else {
            throw TranslatorError.invalidResponse
        }

        return translated.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
