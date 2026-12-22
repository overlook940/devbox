import SwiftUI

struct JsonFormatterTool: DevTool {
    let id = "json"
    let name = "JSON 解析"
    let subtitle = "格式化、压缩、转义校验与树形结构浏览，纯原生高性能渲染"
    let icon = "curlybraces"
    let shortcutDigit = 2
    let keywords = ["json", "format", "pretty", "minify", "parse", "树形", "格式化"]

    func matchPriority(for clipboardText: String) -> Int {
        JsonProcessor.isValidJSON(clipboardText) ? 95 : 0
    }

    @MainActor
    func makeView(context: ToolContext) -> AnyView {
        AnyView(JsonFormatterToolView(appState: context.appState))
    }
}

private enum JsonViewMode: String, CaseIterable {
    case code = "代码视图"
    case tree = "树形视图"
}

private struct JsonFormatterToolView: View {
    @ObservedObject var appState: AppState

    @State private var text: String = ""
    @State private var indentSpaces: Int = 2
    @State private var viewMode: JsonViewMode = .code
    @State private var errorLocation: JsonErrorLocation?

    private var treeNodes: [JsonTreeNode] {
        JsonProcessor.buildTree(from: text) ?? []
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Header
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("JSON 解析与格式化")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(DevBoxTheme.textPrimary)
                    Text("支持 2/4 空格格式化、压缩、转义及行号级语法错误定位")
                        .font(.system(size: 13))
                        .foregroundColor(DevBoxTheme.textLabel)
                }

                Spacer()

                HStack(spacing: 8) {
                    CopyButton(text: text, title: "复制结果")

                    Button {
                        text = ""
                        errorLocation = nil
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

            // Action Toolbar
            HStack(spacing: 8) {
                ActionPillButton(title: "格式化", icon: "wand.and.stars", isPrimary: true) {
                    applyFormat()
                }
                ActionPillButton(title: "压缩", icon: "arrow.down.right.and.arrow.up.left") {
                    applyMinify()
                }
                ActionPillButton(title: "转义", icon: "quote.opening") {
                    text = JsonProcessor.escape(text)
                    errorLocation = nil
                }
                ActionPillButton(title: "去转义", icon: "quote.closing") {
                    text = JsonProcessor.unescape(text)
                    validateCurrent()
                }

                Picker("", selection: $indentSpaces) {
                    Text("2 空格").tag(2)
                    Text("4 空格").tag(4)
                }
                .labelsHidden()
                .frame(width: 86)

                Spacer()

                Picker("", selection: $viewMode) {
                    ForEach(JsonViewMode.allCases, id: \.self) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 164)
            }

            // Error Banner
            if let err = errorLocation {
                HStack(spacing: 8) {
                    Image(systemName: "xmark.octagon.fill")
                        .foregroundColor(DevBoxTheme.errorText)
                    Text(formatErrorMessage(err))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(DevBoxTheme.errorText)
                        .lineLimit(2)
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

            // Editor / Tree Body
            Group {
                if viewMode == .code {
                    CodeTextView(text: $text, isEditable: true, highlightJSON: true, fontSize: 12.5)
                        .padding(4)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(DevBoxTheme.inputBackground)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(errorLocation != nil ? DevBoxTheme.errorBorder : DevBoxTheme.borderSubtle, lineWidth: 1)
                        )
                } else {
                    ScrollView {
                        if treeNodes.isEmpty {
                            Text("请输入有效 JSON 以查看树形结构")
                                .font(.system(size: 13))
                                .foregroundColor(DevBoxTheme.textHint)
                                .frame(maxWidth: .infinity, alignment: .center)
                                .padding(.top, 40)
                        } else {
                            LazyVStack(alignment: .leading, spacing: 4) {
                                OutlineGroup(treeNodes, children: \.children) { node in
                                    HStack(spacing: 8) {
                                        Text(node.key)
                                            .font(.system(size: 12.5, weight: .semibold, design: .monospaced))
                                            .foregroundColor(DevBoxTheme.accent)
                                        Text(node.typeLabel)
                                            .font(.system(size: 10, weight: .semibold))
                                            .foregroundColor(DevBoxTheme.textLabel)
                                            .padding(.horizontal, 5)
                                            .padding(.vertical, 1)
                                            .background(
                                                RoundedRectangle(cornerRadius: 4)
                                                    .fill(DevBoxTheme.secondaryButtonBackground)
                                            )
                                        Text(node.valuePreview)
                                            .font(.system(size: 12.5, design: .monospaced))
                                            .foregroundColor(DevBoxTheme.textPrimary)
                                            .lineLimit(1)
                                        Spacer()
                                        CopyButton(text: node.valuePreview, title: nil, compact: true)
                                    }
                                    .padding(.vertical, 2)
                                }
                            }
                            .padding(12)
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
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .onAppear {
            consumePendingIfNeeded()
            appState.lastOutputText = text
        }
        .onChange(of: appState.pendingInputByTool["json"]) { _, _ in
            consumePendingIfNeeded()
        }
        .onChange(of: text) { _, newVal in
            appState.lastOutputText = newVal
            validateCurrent()
        }
    }

    private func consumePendingIfNeeded() {
        if let pending = appState.consumePendingInput(for: "json") {
            text = pending
            applyFormat()
        }
    }

    private func applyFormat() {
        switch JsonProcessor.format(text, indentSpaces: indentSpaces) {
        case .success(let formatted):
            text = formatted
            errorLocation = nil
        case .failure(let err):
            errorLocation = err
        }
    }

    private func applyMinify() {
        switch JsonProcessor.minify(text) {
        case .success(let minified):
            text = minified
            errorLocation = nil
        case .failure(let err):
            errorLocation = err
        }
    }

    private func validateCurrent() {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            errorLocation = nil
            return
        }
        switch JsonProcessor.format(trimmed, indentSpaces: indentSpaces) {
        case .success:
            errorLocation = nil
        case .failure(let err):
            errorLocation = err
        }
    }

    private func formatErrorMessage(_ err: JsonErrorLocation) -> String {
        if let line = err.line, let col = err.column {
            return "第 \(line) 行 第 \(col) 列语法错误：\(err.message)"
        } else if let line = err.line {
            return "第 \(line) 行语法错误：\(err.message)"
        }
        return "语法错误：\(err.message)"
    }
}

private struct ActionPillButton: View {
    let title: String
    let icon: String
    var isPrimary: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 11.5, weight: .semibold))
                Text(title)
                    .font(.system(size: 12.5, weight: .semibold))
            }
            .foregroundColor(isPrimary ? .white : DevBoxTheme.textSecondary)
            .padding(.horizontal, 11)
            .frame(height: 30)
            .background(
                RoundedRectangle(cornerRadius: 7)
                    .fill(isPrimary ? DevBoxTheme.accent : DevBoxTheme.secondaryButtonBackground)
            )
        }
        .buttonStyle(.plain)
    }
}
