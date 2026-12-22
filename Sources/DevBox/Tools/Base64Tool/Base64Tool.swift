import SwiftUI

struct Base64Tool: DevTool {
    let id = "base64"
    let name = "Base64 转换"
    let subtitle = "实时双向 Base64 编解码，支持标准与 URL-Safe 模式"
    let icon = "doc.text"
    let shortcutDigit = 5
    let keywords = ["base64", "encode", "decode", "编码", "解码", "转换"]

    func matchPriority(for clipboardText: String) -> Int {
        Base64Processor.looksLikeBase64(clipboardText) ? 60 : 0
    }

    @MainActor
    func makeView(context: ToolContext) -> AnyView {
        AnyView(Base64ToolView(appState: context.appState))
    }
}

private struct Base64ToolView: View {
    @ObservedObject var appState: AppState

    @State private var plainText: String = ""
    @State private var encodedText: String = ""
    @State private var urlSafe: Bool = false
    @State private var decodeError: Bool = false
    @State private var isSyncing: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Base64 编解码转换")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(DevBoxTheme.textPrimary)
                    Text("支持 UTF-8 文本与标准 / URL-Safe Base64 字符串实时双向互转")
                        .font(.system(size: 13))
                        .foregroundColor(DevBoxTheme.textLabel)
                }

                Spacer()

                HStack(spacing: 10) {
                    Toggle("URL-Safe", isOn: $urlSafe)
                        .toggleStyle(.switch)
                        .controlSize(.small)
                        .font(.system(size: 12.5, weight: .medium))

                    Button {
                        plainText = ""
                        encodedText = ""
                        decodeError = false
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

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("明文文本 (UTF-8)")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(DevBoxTheme.textLabel)
                    Spacer()
                    CopyButton(text: plainText, title: "复制明文", compact: true)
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
                    Text("Base64 编码结果")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(DevBoxTheme.textLabel)
                    if decodeError {
                        Text("无效的 Base64 格式")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(DevBoxTheme.errorText)
                    }
                    Spacer()
                    CopyButton(text: encodedText, title: "复制 Base64", compact: true)
                }

                CodeTextView(text: $encodedText, isEditable: true, highlightJSON: false, fontSize: 12.5)
                    .padding(4)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(DevBoxTheme.inputBackground)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(decodeError ? DevBoxTheme.errorBorder : DevBoxTheme.borderSubtle, lineWidth: 1)
                    )
            }
        }
        .onAppear {
            if let pending = appState.consumePendingInput(for: "base64") {
                applyExternalInput(pending)
            } else {
                encodeFromPlain()
            }
        }
        .onChange(of: appState.pendingInputByTool["base64"]) { _, _ in
            if let pending = appState.consumePendingInput(for: "base64") {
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
        .onChange(of: urlSafe) { _, _ in
            encodeFromPlain()
        }
    }

    private func applyExternalInput(_ input: String) {
        if Base64Processor.looksLikeBase64(input), let decoded = Base64Processor.decode(input) {
            isSyncing = true
            encodedText = input
            plainText = decoded
            decodeError = false
            appState.lastOutputText = decoded
            isSyncing = false
        } else {
            isSyncing = true
            plainText = input
            encodedText = Base64Processor.encode(input, urlSafe: urlSafe)
            decodeError = false
            appState.lastOutputText = encodedText
            isSyncing = false
        }
    }

    private func encodeFromPlain() {
        isSyncing = true
        encodedText = Base64Processor.encode(plainText, urlSafe: urlSafe)
        decodeError = false
        appState.lastOutputText = encodedText
        isSyncing = false
    }

    private func decodeFromEncoded() {
        isSyncing = true
        let trimmed = encodedText.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            plainText = ""
            decodeError = false
            appState.lastOutputText = ""
        } else if let decoded = Base64Processor.decode(trimmed) {
            plainText = decoded
            decodeError = false
            appState.lastOutputText = decoded
        } else {
            decodeError = true
        }
        isSyncing = false
    }
}
