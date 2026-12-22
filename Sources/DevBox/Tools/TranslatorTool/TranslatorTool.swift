import SwiftUI
#if canImport(Translation)
import Translation
#endif

struct TranslatorTool: DevTool {
    let id = "translator"
    let name = "翻译"
    let subtitle = "系统离线翻译 (macOS 15+) / 自定义 API 与编程变量命名建议"
    let icon = "globe"
    let shortcutDigit = 4
    let keywords = ["translate", "translator", "naming", "camel", "snake", "翻译", "命名", "变量"]

    func matchPriority(for clipboardText: String) -> Int {
        0
    }

    @MainActor
    func makeView(context: ToolContext) -> AnyView {
        AnyView(TranslatorToolView(appState: context.appState))
    }
}

private struct TranslatorToolView: View {
    @ObservedObject var appState: AppState

    @State private var inputText: String = ""
    @State private var outputText: String = ""
    @State private var mode: TranslatorMode = .translate
    @State private var isTranslating = false
    @State private var errorMessage: String?

    #if canImport(Translation)
    @State private var translationConfigStorage: Any?
    #endif

    private var namingSuggestions: NamingSuggestions? {
        guard mode == .naming else { return nil }
        let source = !outputText.isEmpty && !TranslatorService.containsChinese(outputText)
            ? outputText
            : (!TranslatorService.containsChinese(inputText) ? inputText : "")
        return NamingSuggestions.generate(from: source)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("翻译与变量命名")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(DevBoxTheme.textPrimary)
                    Text("支持系统离线翻译 (macOS 15+)、OpenAI / DeepL 及驼峰蛇形命名建议")
                        .font(.system(size: 13))
                        .foregroundColor(DevBoxTheme.textLabel)
                }

                Spacer()

                HStack(spacing: 8) {
                    Picker("", selection: $mode) {
                        ForEach(TranslatorMode.allCases) { m in
                            Text(m.rawValue).tag(m)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 196)

                    Button {
                        triggerTranslation()
                    } label: {
                        HStack(spacing: 6) {
                            if isTranslating {
                                ProgressView()
                                    .controlSize(.small)
                            } else {
                                Image(systemName: "sparkles")
                                    .font(.system(size: 12, weight: .semibold))
                            }
                            Text(isTranslating ? "处理中…" : "立即翻译")
                                .font(.system(size: 13, weight: .semibold))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .frame(height: 32)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(DevBoxTheme.accent)
                        )
                    }
                    .buttonStyle(.plain)
                    .disabled(isTranslating || inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }

            // Input
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("待翻译文本 / 中文概念")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(DevBoxTheme.textLabel)
                    Spacer()
                    Text(engineBadge)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(DevBoxTheme.textMuted)
                }

                CodeTextView(text: $inputText, isEditable: true, highlightJSON: false, fontSize: 13)
                    .padding(4)
                    .frame(height: 110)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(DevBoxTheme.inputBackground)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(DevBoxTheme.borderSubtle, lineWidth: 1)
                    )
            }

            if let err = errorMessage {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(DevBoxTheme.errorText)
                    Text(err)
                        .font(.system(size: 12))
                        .foregroundColor(DevBoxTheme.errorText)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(DevBoxTheme.errorBackground)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(DevBoxTheme.errorBorder, lineWidth: 1)
                )
            }

            // Output
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(mode == .naming ? "英文短语与命名建议" : "翻译结果")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(DevBoxTheme.textLabel)
                    Spacer()
                    CopyButton(text: outputText, title: "复制结果", compact: true)
                }

                if mode == .naming, let suggestions = namingSuggestions {
                    VStack(spacing: 0) {
                        NamingRow(label: "camelCase (小驼峰)", value: suggestions.camelCase, showDivider: true)
                        NamingRow(label: "snake_case (蛇形)", value: suggestions.snakeCase, showDivider: true)
                        NamingRow(label: "PascalCase (大驼峰)", value: suggestions.pascalCase, showDivider: true)
                        NamingRow(label: "kebab-case (短横线)", value: suggestions.kebabCase, showDivider: true)
                        NamingRow(label: "CONSTANT_CASE (常量)", value: suggestions.constantCase, showDivider: false)
                    }
                    .padding(.horizontal, 14)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(DevBoxTheme.cardBackground)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(DevBoxTheme.borderSubtle, lineWidth: 1)
                    )
                } else {
                    CodeTextView(text: $outputText, isEditable: false, highlightJSON: false, fontSize: 13)
                        .padding(4)
                        .frame(maxHeight: .infinity)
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
        .modifier(SystemTranslationModifier(
            configStorage: systemConfigBinding,
            inputText: inputText,
            onResult: { translated in
                outputText = translated
                appState.lastOutputText = translated
                errorMessage = nil
                isTranslating = false
            },
            onError: { err in
                errorMessage = err
                isTranslating = false
            }
        ))
        .onAppear {
            if let pending = appState.consumePendingInput(for: "translator") {
                inputText = pending
            }
        }
        .onChange(of: appState.pendingInputByTool["translator"]) { _, _ in
            if let pending = appState.consumePendingInput(for: "translator") {
                inputText = pending
            }
        }
    }

    private var engineBadge: String {
        switch appState.translationProvider {
        case "openai": return "引擎：OpenAI 兼容 (\(appState.translationModel))"
        case "deepl": return "引擎：DeepL API"
        default:
            if #available(macOS 15.0, *) {
                return "引擎：macOS 系统离线翻译"
            } else {
                return "引擎：在线 API（当前系统需在设置中配置 Key）"
            }
        }
    }

    #if canImport(Translation)
    private var systemConfigBinding: Binding<Any?> {
        $translationConfigStorage
    }
    #else
    private var systemConfigBinding: Binding<Any?> {
        .constant(nil)
    }
    #endif

    private func triggerTranslation() {
        let trimmed = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        errorMessage = nil

        // If naming mode and already English, generate locally with zero latency
        if mode == .naming && !TranslatorService.containsChinese(trimmed) {
            outputText = trimmed
            if let suggestions = NamingSuggestions.generate(from: trimmed) {
                appState.lastOutputText = suggestions.camelCase
            }
            return
        }

        if appState.translationProvider == "system" {
            #if canImport(Translation)
            if #available(macOS 15.0, *) {
                isTranslating = true
                let isZh = TranslatorService.containsChinese(trimmed)
                let source = Locale.Language(identifier: isZh ? "zh-Hans" : "en")
                let target = Locale.Language(identifier: isZh ? "en" : "zh-Hans")
                if var existing = translationConfigStorage as? TranslationSession.Configuration {
                    existing.source = source
                    existing.target = target
                    existing.invalidate()
                    translationConfigStorage = existing
                } else {
                    translationConfigStorage = TranslationSession.Configuration(source: source, target: target)
                }
                return
            }
            #endif
            errorMessage = "当前系统低于 macOS 15，请在「偏好设置」中切换为 OpenAI 兼容或 DeepL 引擎。"
            return
        }

        isTranslating = true
        let provider = appState.translationProvider
        let endpoint = appState.translationEndpoint
        let model = appState.translationModel
        let apiKey = KeychainHelper.load(account: "translation_api_key")
        let currentMode = mode

        Task { @MainActor in
            do {
                let result = try await TranslatorService.translateOnline(
                    text: trimmed,
                    mode: currentMode,
                    provider: provider,
                    endpoint: endpoint,
                    model: model,
                    apiKey: apiKey
                )
                outputText = result
                appState.lastOutputText = result
            } catch {
                errorMessage = error.localizedDescription
            }
            isTranslating = false
        }
    }
}

private struct NamingRow: View {
    let label: String
    let value: String
    let showDivider: Bool

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(label)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundColor(DevBoxTheme.textLabel)
                Spacer()
                HStack(spacing: 10) {
                    Text(value)
                        .font(.system(size: 13.5, weight: .semibold, design: .monospaced))
                        .foregroundColor(DevBoxTheme.textPrimary)
                        .textSelection(.enabled)
                    CopyButton(text: value, title: nil, compact: true)
                }
            }
            .frame(height: 40)

            if showDivider {
                Rectangle()
                    .fill(DevBoxTheme.borderSubtle)
                    .frame(height: 1)
            }
        }
    }
}

private struct SystemTranslationModifier: ViewModifier {
    @Binding var configStorage: Any?
    let inputText: String
    let onResult: (String) -> Void
    let onError: (String) -> Void

    func body(content: Content) -> some View {
        #if canImport(Translation)
        if #available(macOS 15.0, *) {
            content.translationTask(configStorage as? TranslationSession.Configuration) { session in
                let trimmed = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty else { return }
                do {
                    let response = try await session.translate(trimmed)
                    await MainActor.run {
                        onResult(response.targetText)
                    }
                } catch {
                    await MainActor.run {
                        onError("系统离线翻译失败：\(error.localizedDescription)")
                    }
                }
            }
        } else {
            content
        }
        #else
        content
        #endif
    }
}
