import SwiftUI

struct UuidHashTool: DevTool {
    let id = "uuid-hash"
    let name = "UUID / 哈希"
    let subtitle = "批量生成 UUID v4 与实时计算 MD5 / SHA-1 / SHA-256 / SHA-512"
    let icon = "key"
    let shortcutDigit = 6
    let keywords = ["uuid", "guid", "hash", "md5", "sha1", "sha256", "sha512", "哈希"]

    func matchPriority(for clipboardText: String) -> Int {
        0
    }

    @MainActor
    func makeView(context: ToolContext) -> AnyView {
        AnyView(UuidHashToolView(appState: context.appState))
    }
}

private enum UuidHashTab: String, CaseIterable {
    case uuid = "UUID 生成"
    case hash = "哈希计算"
}

private struct UuidHashToolView: View {
    @ObservedObject var appState: AppState

    @State private var activeTab: UuidHashTab = .uuid
    @State private var uuidCount: Int = 5
    @State private var uuidUppercase: Bool = false
    @State private var uuidHyphens: Bool = true
    @State private var generatedUUIDs: [String] = UuidHashProcessor.generateUUIDs(count: 5, uppercase: false, includeHyphens: true)

    @State private var hashInput: String = "DevBox"
    @State private var hashUppercase: Bool = false

    private var digests: HashDigests {
        UuidHashProcessor.computeHashes(for: hashInput, uppercase: hashUppercase)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("UUID 生成与哈希摘要")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(DevBoxTheme.textPrimary)
                    Text("原生 CryptoKit 零依赖高速计算，支持大小写及连字符配置")
                        .font(.system(size: 13))
                        .foregroundColor(DevBoxTheme.textLabel)
                }

                Spacer()

                Picker("", selection: $activeTab) {
                    ForEach(UuidHashTab.allCases, id: \.self) { tab in
                        Text(tab.rawValue).tag(tab)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 180)
            }

            if activeTab == .uuid {
                HStack(spacing: 12) {
                    Picker("数量", selection: $uuidCount) {
                        Text("1 个").tag(1)
                        Text("5 个").tag(5)
                        Text("10 个").tag(10)
                    }
                    .frame(width: 110)

                    Toggle("大写", isOn: $uuidUppercase)
                        .toggleStyle(.switch)
                        .controlSize(.small)

                    Toggle("包含连字符 (-)", isOn: $uuidHyphens)
                        .toggleStyle(.switch)
                        .controlSize(.small)

                    Spacer()

                    CopyButton(text: generatedUUIDs.joined(separator: "\n"), title: "全部复制")

                    Button {
                        regenerate()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.clockwise")
                                .font(.system(size: 12, weight: .semibold))
                            Text("重新生成")
                                .font(.system(size: 13, weight: .semibold))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .frame(height: 30)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(DevBoxTheme.accent)
                        )
                    }
                    .buttonStyle(.plain)
                }

                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(Array(generatedUUIDs.enumerated()), id: \.offset) { idx, item in
                            HStack {
                                Text("\(idx + 1).")
                                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                                    .foregroundColor(DevBoxTheme.textHint)
                                    .frame(width: 28, alignment: .leading)

                                Text(item)
                                    .font(.system(size: 13.5, weight: .semibold, design: .monospaced))
                                    .foregroundColor(DevBoxTheme.textPrimary)
                                    .textSelection(.enabled)

                                Spacer()

                                CopyButton(text: item, title: nil, compact: true)
                            }
                            .padding(.horizontal, 14)
                            .frame(height: 40)

                            if idx < generatedUUIDs.count - 1 {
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
                .onChange(of: uuidCount) { _, _ in regenerate() }
                .onChange(of: uuidUppercase) { _, _ in regenerate() }
                .onChange(of: uuidHyphens) { _, _ in regenerate() }
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("输入原文")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(DevBoxTheme.textLabel)
                        Spacer()
                        Toggle("大写十六进制", isOn: $hashUppercase)
                            .toggleStyle(.switch)
                            .controlSize(.small)
                    }

                    CodeTextView(text: $hashInput, isEditable: true, highlightJSON: false, fontSize: 12.5)
                        .padding(4)
                        .frame(height: 100)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(DevBoxTheme.inputBackground)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(DevBoxTheme.borderSubtle, lineWidth: 1)
                        )

                    VStack(spacing: 0) {
                        HashRow(label: "MD5", value: digests.md5, showDivider: true)
                        HashRow(label: "SHA-1", value: digests.sha1, showDivider: true)
                        HashRow(label: "SHA-256", value: digests.sha256, showDivider: true)
                        HashRow(label: "SHA-512", value: digests.sha512, showDivider: false)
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
                }
                .onChange(of: hashInput) { _, _ in
                    appState.lastOutputText = digests.sha256
                }
                .onChange(of: hashUppercase) { _, _ in
                    appState.lastOutputText = digests.sha256
                }
            }

            Spacer(minLength: 0)
        }
        .onAppear {
            if let pending = appState.consumePendingInput(for: "uuid-hash") {
                activeTab = .hash
                hashInput = pending
            }
            appState.lastOutputText = activeTab == .uuid ? generatedUUIDs.joined(separator: "\n") : digests.sha256
        }
    }

    private func regenerate() {
        generatedUUIDs = UuidHashProcessor.generateUUIDs(
            count: uuidCount,
            uppercase: uuidUppercase,
            includeHyphens: uuidHyphens
        )
        appState.lastOutputText = generatedUUIDs.joined(separator: "\n")
    }
}

private struct HashRow: View {
    let label: String
    let value: String
    let showDivider: Bool

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Text(label)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(DevBoxTheme.textLabel)
                    .frame(width: 68, alignment: .leading)

                Text(value)
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .foregroundColor(DevBoxTheme.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .textSelection(.enabled)

                Spacer()

                CopyButton(text: value, title: nil, compact: true)
            }
            .frame(height: 44)

            if showDivider {
                Rectangle()
                    .fill(DevBoxTheme.borderSubtle)
                    .frame(height: 1)
            }
        }
    }
}
