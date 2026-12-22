import KeyboardShortcuts
import SwiftUI

struct CommandHeaderView: View {
    @ObservedObject var appState: AppState
    @ObservedObject var panelManager: PanelManager
    @FocusState.Binding var isSearchFocused: Bool

    var onSearchSubmit: () -> Void

    var body: some View {
        HStack {
            HStack(spacing: 16) {
                Color.clear
                    .frame(width: 68, height: 1)

                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(DevBoxTheme.textLabel)

                    TextField("搜索工具或直接粘贴内容自动识别…", text: $appState.searchQuery)
                        .textFieldStyle(.plain)
                        .font(.system(size: 13))
                        .foregroundColor(DevBoxTheme.textPrimary)
                        .focused($isSearchFocused)
                        .onSubmit {
                            onSearchSubmit()
                        }
                        .onChange(of: appState.searchQuery) { _, newValue in
                            routeIfPastedPayload(newValue)
                        }

                    if !appState.searchQuery.isEmpty {
                        Button {
                            appState.searchQuery = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 12))
                                .foregroundColor(DevBoxTheme.textHint)
                        }
                        .buttonStyle(.plain)
                    } else {
                        Text("⌘K")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(DevBoxTheme.textHint)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(
                                Capsule()
                                    .fill(DevBoxTheme.secondaryButtonBackground)
                            )
                    }
                }
                .padding(.horizontal, 12)
                .frame(width: 360, height: 34)
                .devboxGlassCapsule(tint: DevBoxTheme.inputBackground, interactive: true)
                .overlay(
                    Capsule()
                        .stroke(isSearchFocused ? DevBoxTheme.accent.opacity(0.65) : Color.clear, lineWidth: 1.5)
                )
            }

            Spacer()

            HStack(spacing: 8) {
                Text(hotkeyLabel)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(DevBoxTheme.textMuted)
                    .padding(.horizontal, 10)
                    .frame(height: 28)
                    .devboxGlassCapsule(tint: DevBoxTheme.cardBackground)

                Button {
                    panelManager.togglePin()
                } label: {
                    Image(systemName: panelManager.isPinned ? "pin.fill" : "pin")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundColor(panelManager.isPinned ? DevBoxTheme.accent : DevBoxTheme.textMuted)
                        .frame(width: 30, height: 30)
                }
                .buttonStyle(.plain)
                .devboxGlassCapsule(
                    tint: panelManager.isPinned ? DevBoxTheme.activeNavBackground : DevBoxTheme.cardBackground,
                    interactive: true
                )
                .help(panelManager.isPinned ? "取消窗口置顶" : "窗口置顶")

                Button {
                    panelManager.hide()
                } label: {
                    Image(systemName: "eye.slash")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundColor(DevBoxTheme.textMuted)
                        .frame(width: 30, height: 30)
                }
                .buttonStyle(.plain)
                .devboxGlassCapsule(tint: DevBoxTheme.cardBackground, interactive: true)
                .help("隐藏至菜单栏 (ESC)")

                Button {
                    appState.showSettings = true
                } label: {
                    Image(systemName: "gearshape")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundColor(DevBoxTheme.textMuted)
                        .frame(width: 30, height: 30)
                }
                .buttonStyle(.plain)
                .devboxGlassCapsule(tint: DevBoxTheme.cardBackground, interactive: true)
                .help("偏好设置")
            }
        }
        .padding(.horizontal, 16)
        .frame(height: 54)
        .background(WindowDragArea())
    }

    private var hotkeyLabel: String {
        if let shortcut = KeyboardShortcuts.getShortcut(for: .toggleMainPanel) {
            return "\(shortcut.description) 呼出"
        }
        return "⌥ Space 呼出"
    }

    private func routeIfPastedPayload(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 6 else { return }

        let looksLikeData = trimmed.contains("{")
            || trimmed.contains("[")
            || trimmed.contains("%")
            || trimmed.contains("http")
            || (trimmed.count >= 10 && trimmed.allSatisfy(\.isNumber))
            || trimmed.contains("-") && trimmed.contains(":")

        guard looksLikeData,
              let match = ClipboardRouter.shared.detectBestMatch(for: trimmed) else {
            return
        }

        appState.setPendingInput(trimmed, for: match.tool.id, switchTool: true)
        appState.searchQuery = ""
    }
}
