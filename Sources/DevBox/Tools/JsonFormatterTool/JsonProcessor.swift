import Foundation

struct JsonErrorLocation: Error, Equatable {
    let message: String
    let line: Int?
    let column: Int?
}

struct JsonTreeNode: Identifiable {
    let id: String
    let key: String
    let valuePreview: String
    let typeLabel: String
    let children: [JsonTreeNode]?
}

enum JsonProcessor {
    static func isValidJSON(_ text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.hasPrefix("{") || trimmed.hasPrefix("[") else { return false }
        guard let data = trimmed.data(using: .utf8) else { return false }
        return (try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])) != nil
    }

    static func format(_ text: String, indentSpaces: Int = 2) -> Result<String, JsonErrorLocation> {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let data = trimmed.data(using: .utf8) else {
            return .failure(JsonErrorLocation(message: "输入为空", line: nil, column: nil))
        }

        do {
            let obj = try JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
            let prettyData = try JSONSerialization.data(withJSONObject: obj, options: [.prettyPrinted, .sortedKeys])
            guard var formatted = String(data: prettyData, encoding: .utf8) else {
                return .failure(JsonErrorLocation(message: "UTF-8 编码失败", line: nil, column: nil))
            }
            // JSONSerialization uses 2 spaces by default; adjust if 4 requested
            if indentSpaces == 4 {
                formatted = formatted
                    .components(separatedBy: "\n")
                    .map { line in
                        let leadingSpaces = line.prefix(while: { $0 == " " }).count
                        if leadingSpaces > 0 {
                            return String(repeating: " ", count: leadingSpaces * 2) + line.dropFirst(leadingSpaces)
                        }
                        return line
                    }
                    .joined(separator: "\n")
            }
            return .success(formatted)
        } catch {
            return .failure(extractError(from: error, source: trimmed))
        }
    }

    static func minify(_ text: String) -> Result<String, JsonErrorLocation> {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let data = trimmed.data(using: .utf8) else {
            return .failure(JsonErrorLocation(message: "输入为空", line: nil, column: nil))
        }

        do {
            let obj = try JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
            let minData = try JSONSerialization.data(withJSONObject: obj, options: [.sortedKeys])
            guard let minified = String(data: minData, encoding: .utf8) else {
                return .failure(JsonErrorLocation(message: "UTF-8 编码失败", line: nil, column: nil))
            }
            return .success(minified)
        } catch {
            return .failure(extractError(from: error, source: trimmed))
        }
    }

    static func escape(_ text: String) -> String {
        guard let data = try? JSONSerialization.data(withJSONObject: text, options: [.fragmentsAllowed]),
              let encoded = String(data: data, encoding: .utf8) else {
            return text
        }
        if encoded.hasPrefix("\""), encoded.hasSuffix("\""), encoded.count >= 2 {
            return String(encoded.dropFirst().dropLast())
        }
        return encoded
    }

    static func unescape(_ text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let wrapped = trimmed.hasPrefix("\"") && trimmed.hasSuffix("\"") ? trimmed : "\"\(trimmed)\""
        guard let data = wrapped.data(using: .utf8),
              let decoded = try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed]) as? String else {
            return text
                .replacingOccurrences(of: "\\\"", with: "\"")
                .replacingOccurrences(of: "\\n", with: "\n")
                .replacingOccurrences(of: "\\t", with: "\t")
                .replacingOccurrences(of: "\\\\", with: "\\")
        }
        return decoded
    }

    static func buildTree(from text: String) -> [JsonTreeNode]? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let data = trimmed.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed]) else {
            return nil
        }
        return makeNodes(key: "root", value: obj, path: "root").children ?? [makeNodes(key: "root", value: obj, path: "root")]
    }

    private static func makeNodes(key: String, value: Any, path: String) -> JsonTreeNode {
        if let dict = value as? [String: Any] {
            let sortedKeys = dict.keys.sorted()
            let children = sortedKeys.map { k in
                makeNodes(key: k, value: dict[k] as Any, path: "\(path).\(k)")
            }
            return JsonTreeNode(
                id: path,
                key: key,
                valuePreview: "{\(dict.count) 个键}",
                typeLabel: "Object",
                children: children
            )
        } else if let array = value as? [Any] {
            let children = array.enumerated().map { idx, item in
                makeNodes(key: "[\(idx)]", value: item, path: "\(path)[\(idx)]")
            }
            return JsonTreeNode(
                id: path,
                key: key,
                valuePreview: "[\(array.count) 项]",
                typeLabel: "Array",
                children: children
            )
        } else if let str = value as? String {
            return JsonTreeNode(id: path, key: key, valuePreview: "\"\(str)\"", typeLabel: "String", children: nil)
        } else if let num = value as? NSNumber {
            if CFGetTypeID(num) == CFBooleanGetTypeID() {
                return JsonTreeNode(id: path, key: key, valuePreview: num.boolValue ? "true" : "false", typeLabel: "Bool", children: nil)
            }
            return JsonTreeNode(id: path, key: key, valuePreview: "\(num)", typeLabel: "Number", children: nil)
        } else if value is NSNull {
            return JsonTreeNode(id: path, key: key, valuePreview: "null", typeLabel: "Null", children: nil)
        } else {
            return JsonTreeNode(id: path, key: key, valuePreview: "\(value)", typeLabel: "Value", children: nil)
        }
    }

    private static func extractError(from error: Error, source: String) -> JsonErrorLocation {
        let nsError = error as NSError
        let debugDesc = (nsError.userInfo[NSDebugDescriptionErrorKey] as? String) ?? error.localizedDescription

        var line: Int?
        var column: Int?

        if let lineMatch = debugDesc.range(of: #"line\s+(\d+)"#, options: .regularExpression) {
            let digits = debugDesc[lineMatch].filter(\.isNumber)
            line = Int(digits)
        }
        if let colMatch = debugDesc.range(of: #"column\s+(\d+)"#, options: .regularExpression) {
            let digits = debugDesc[colMatch].filter(\.isNumber)
            column = Int(digits)
        }

        if line == nil, let charIdxMatch = debugDesc.range(of: #"around character\s+(\d+)"#, options: .regularExpression) {
            let digits = debugDesc[charIdxMatch].filter(\.isNumber)
            if let offset = Int(digits), offset <= source.count {
                let prefix = source.prefix(offset)
                let lines = prefix.components(separatedBy: "\n")
                line = lines.count
                column = (lines.last?.count ?? 0) + 1
            }
        }

        return JsonErrorLocation(message: debugDesc, line: line, column: column)
    }
}
