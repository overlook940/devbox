import KeyboardShortcuts
import LaunchAtLogin
import SwiftUI

struct SettingsView: View {
    @ObservedObject var appState: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var apiKeyInput: String = KeychainHelper.load(account: "translation_api_key")
    @State private var savedBanner: Bool = false

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("偏好设置")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(DevBoxTheme.textPrimary)
                    Text("v\(appVersion)")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(DevBoxTheme.textLabel)
                }
                Spacer()
                Button("完成") {
                    KeychainHelper.save(apiKeyInput, for: "translation_api_key")
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
            }

            Form {
                Section("常规与快捷键") {
                    HStack {
                        Text("全局呼出快捷键")
                        Spacer()
                        KeyboardShortcuts.Recorder(for: .toggleMainPanel)
                    }

                    LaunchAtLogin.Toggle("开机自动启动 DevBox")

                    Toggle("呼出时自动识别剪贴板并切换工具", isOn: $appState.autoRouteClipboard)
                }

                Section("翻译服务") {
                    Picker("翻译引擎", selection: $appState.translationProvider) {
                        Text("系统离线翻译 (macOS 15+)").tag("system")
                        Text("OpenAI 兼容接口").tag("openai")
                        Text("DeepL API").tag("deepl")
                    }

                    if appState.translationProvider != "system" {
                        TextField("接口地址 (Endpoint)", text: $appState.translationEndpoint)
                            .textFieldStyle(.roundedBorder)

                        if appState.translationProvider == "openai" {
                            TextField("模型名称 (Model)", text: $appState.translationModel)
                                .textFieldStyle(.roundedBorder)
                        }

                        SecureField("API Key（安全存储于系统钥匙串）", text: $apiKeyInput)
                            .textFieldStyle(.roundedBorder)

                        HStack {
                            Spacer()
                            if savedBanner {
                                Text("已保存至钥匙串")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundColor(DevBoxTheme.statusGreen)
                            }
                            Button("保存密钥") {
                                KeychainHelper.save(apiKeyInput, for: "translation_api_key")
                                savedBanner = true
                                Task { @MainActor in
                                    try? await Task.sleep(nanoseconds: 1_500_000_000)
                                    savedBanner = false
                                }
                            }
                        }
                    }
                }
            }
            .formStyle(.grouped)
        }
        .padding(20)
        .background(DevBoxTheme.windowBackground)
    }
}
