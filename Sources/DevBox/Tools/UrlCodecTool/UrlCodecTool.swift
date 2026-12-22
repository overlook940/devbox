import SwiftUI

struct UrlCodecTool: DevTool {
    let id = "url"
    let name = "URL 编解码"
    let subtitle = "实时双向 URL Encode / Decode 及 Query 参数自动拆解"
    let icon = "link"
    let shortcutDigit = 3
    let keywords = ["url", "encode", "decode", "query", "percent", "编码", "解码"]

    func matchPriority(for clipboardText: String) -> Int {
        let trimmed = clipboardText.trimmingCharacters(in: .whitespacesAndNewlines)
        if UrlProcessor.containsPercentEncoding(trimmed) {
            return 85
        }
        if (trimmed.hasPrefix("http://") || trimmed.hasPrefix("https://")) && trimmed.contains("?") {
            return 80
        }
        return 0
    }

    @MainActor
    func makeView(context: ToolContext) -> AnyView {
        AnyView(UrlCodecToolView(appState: context.appState))
    }
}

private struct UrlCodecToolView: View {
    @ObservedObject var appState: AppState

    @State private var plainText: String = ""
    @State private var encodedText: String = ""
    @State private var mode: UrlEncodingMode = .component
    @State private var isSyncing = false

    private var queryParams: [UrlQueryParameter] {
        let candidate = plainText.contains("?") || plainText.contains("=") ? plainText : encodedText
        return UrlProcessor.parseQueryParameters(from: candidate)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("URL 编解码与参数解析")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(DevBoxTheme.textPrimary)
                    Text("支持完整参数编码与保留字符编码切换，自动解析 Query Key-Value 表格")
                        .font(.system(size: 13))
                        .foregroundColor(DevBoxTheme.textLabel)
                }

                Spacer()

                HStack(spacing: 8) {
                    Picker("", selection: $mode) {
                        ForEach(UrlEncodingMode.allCases) { m in
                            Text(m.rawValue).tag(m)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 148)

                    Button {
                        plainText = ""
                        encodedText = ""
                        appState.lastOutputText = ""
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "trash")
                                .font(.system(size: 12))
                            Text("清空")
                                .font(.system(size: 13, weight: .medium))
                        }
                        .foregroundColor(DevBoxTheme.textSecondary)
                        .padding(.horizontal, 10)
                        .frame(height: 30)
                        .background(
                            RoundedRectangle(cornerRadius: 7)
                                .fill(DevBoxTheme.secondaryButtonBackground)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            // Dual Pane
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("原文 / 解码后 (Decoded)")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(DevBoxTheme.textLabel)
                        Spacer()
                        CopyButton(text: plainText, title: "复制", compact: true)
                    }

                    CodeTextView(text: $plainText, isEditable: true, highlightJSON: false, fontSize: 12.5)
                        .padding(4)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(DevBoxTheme.inputBackground)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(DevBoxTheme.borderSubtle, lineWidth: 1)
                        )
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("编码结果 (Encoded)")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(DevBoxTheme.textLabel)
                        Spacer()
                        CopyButton(text: encodedText, title: "复制", compact: true)
                    }

                    CodeTextView(text: $encodedText, isEditable: true, highlightJSON: false, fontSize: 12.5)
                        .padding(4)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(DevBoxTheme.inputBackground)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(DevBoxTheme.borderSubtle, lineWidth: 1)
                        )
                }
            }
            .frame(height: 190)

            // Query Parameters Table
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Query 参数解析 (\(queryParams.count))")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundColor(DevBoxTheme.textLabel)
                    Spacer()
                }

                if queryParams.isEmpty {
                    Text("输入包含 ?key=value 的 URL 后将自动解析参数表")
                        .font(.system(size: 12))
                        .foregroundColor(DevBoxTheme.textHint)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(DevBoxTheme.cardBackground)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(DevBoxTheme.borderSubtle, lineWidth: 1)
                        )
                } else {
                    ScrollView {
                        VStack(spacing: 0) {
                            ForEach(Array(queryParams.enumerated()), id: \.element.id) { index, param in
                                HStack(spacing: 12) {
                                    Text(param.key)
                                        .font(.system(size: 12.5, weight: .semibold, design: .monospaced))
                                        .foregroundColor(DevBoxTheme.accent)
                                        .frame(width: 150, alignment: .leading)
                                        .textSelection(.enabled)

                                    Text(param.value)
                                        .font(.system(size: 12.5, design: .monospaced))
                                        .foregroundColor(DevBoxTheme.textPrimary)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .textSelection(.enabled)

                                    CopyButton(text: param.value, title: nil, compact: true)
                                }
                                .padding(.horizontal, 12)
                                .frame(height: 36)

                                if index < queryParams.count - 1 {
                                    Rectangle()
                                        .fill(DevBoxTheme.borderSubtle)
                                        .frame(height: 1)
                                }
                            }
                        }
                    }
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(DevBoxTheme.cardBackground)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(DevBoxTheme.borderSubtle, lineWidth: 1)
                    )
                }
            }
            .frame(maxHeight: .infinity)
        }
        .onAppear {
            if let pending = appState.consumePendingInput(for: "url") {
                applyExternalInput(pending)
            } else {
                encodeFromPlain()
            }
        }
        .onChange(of: appState.pendingInputByTool["url"]) { _, _ in
            if let pending = appState.consumePendingInput(for: "url") {
                applyExternalInput(pending)
            }
        }
        .onChange(of: plainText) { _, _ in
            guard !isSyncing else { return }
            encodeFromPlain()
        }
        .onChange(of: encodedText) { _, _ in
            guard !isSyncing else { return }
            decodeFromEncoded()
        }
        .onChange(of: mode) { _, _ in
            encodeFromPlain()
        }
    }

    private func applyExternalInput(_ input: String) {
        if UrlProcessor.containsPercentEncoding(input) {
            isSyncing = true
            encodedText = input
            plainText = UrlProcessor.decode(input)
            appState.lastOutputText = plainText
            isSyncing = false
        } else {
            isSyncing = true
            plainText = input
            encodedText = UrlProcessor.encode(input, mode: mode)
            appState.lastOutputText = encodedText
            isSyncing = false
        }
    }

    private func encodeFromPlain() {
        isSyncing = true
        encodedText = UrlProcessor.encode(plainText, mode: mode)
        appState.lastOutputText = encodedText
        isSyncing = false
    }

    private func decodeFromEncoded() {
        isSyncing = true
        plainText = UrlProcessor.decode(encodedText)
        appState.lastOutputText = plainText
        isSyncing = false
    }
}
