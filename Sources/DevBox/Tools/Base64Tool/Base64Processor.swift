import Foundation

enum Base64Processor {
    static func encode(_ text: String, urlSafe: Bool = false) -> String {
        guard let data = text.data(using: .utf8) else { return "" }
        var encoded = data.base64EncodedString()
        if urlSafe {
            encoded = encoded
                .replacingOccurrences(of: "+", with: "-")
                .replacingOccurrences(of: "/", with: "_")
                .replacingOccurrences(of: "=", with: "")
        }
        return encoded
    }

    static func decode(_ base64: String) -> String? {
        var normalized = base64
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")

        let remainder = normalized.count % 4
        if remainder > 0 {
            normalized += String(repeating: "=", count: 4 - remainder)
        }

        guard let data = Data(base64Encoded: normalized, options: [.ignoreUnknownCharacters]),
              let decoded = String(data: data, encoding: .utf8) else {
            return nil
        }
        return decoded
    }

    static func looksLikeBase64(_ text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 12, !trimmed.contains(" "), !trimmed.contains("\n") else { return false }
        guard trimmed.range(of: "^[A-Za-z0-9+/=_-]+$", options: .regularExpression) != nil else { return false }
        guard let decoded = decode(trimmed), !decoded.isEmpty else { return false }
        return decoded.unicodeScalars.allSatisfy { scalar in
            scalar.value >= 32 || scalar == "\n" || scalar == "\r" || scalar == "\t"
        }
    }
}
