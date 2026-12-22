import SwiftUI

struct SidebarView: View {
    @ObservedObject var appState: AppState
    let tools: [any DevTool]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("开发工具")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(DevBoxTheme.textLabel)
                    .padding(.horizontal, 4)
                    .padding(.bottom, 4)

                ForEach(tools, id: \.id) { tool in
                    SidebarToolRow(
                        tool: tool,
                        isSelected: appState.selectedToolId == tool.id
                    ) {
                        appState.selectedToolId = tool.id
                    }
                }

                if tools.isEmpty {
                    Text("没有匹配的工具")
                        .font(.system(size: 12))
                        .foregroundColor(DevBoxTheme.textHint)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 12)
                }
            }

            Spacer()

            if let suggestion = appState.clipboardSuggestion {
                ClipboardDetectionCard(suggestion: suggestion) {
                    appState.setPendingInput(suggestion.rawText, for: suggestion.toolId, switchTool: true)
                }
            } else {
                ClipboardEmptyCard()
            }
        }
        .padding(.vertical, 16)
        .padding(.horizontal, 12)
        .frame(width: 224)
        .frame(maxHeight: .infinity)
        .background(DevBoxTheme.sidebarBackground)
        .overlay(alignment: .trailing) {
            Rectangle()
                .fill(DevBoxTheme.borderSubtle)
                .frame(width: 1)
        }
    }
}

private struct SidebarToolRow: View {
    let tool: any DevTool
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                HStack(spacing: 8) {
                    Image(systemName: tool.icon)
                        .font(.system(size: 13.5, weight: isSelected ? .semibold : .medium))
                        .foregroundColor(isSelected ? DevBoxTheme.accent : DevBoxTheme.textLabel)
                        .frame(width: 16)

                    Text(tool.name)
                        .font(.system(size: 13, weight: isSelected ? .semibold : .medium))
                        .foregroundColor(isSelected ? DevBoxTheme.activeNavText : DevBoxTheme.textSecondary)
                }

                Spacer()

                Text("⌘\(tool.shortcutDigit)")
                    .font(.system(size: 11, weight: isSelected ? .semibold : .medium))
                    .foregroundColor(isSelected ? DevBoxTheme.accent : DevBoxTheme.textHint)
            }
            .padding(.horizontal, 10)
            .frame(height: 36)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(isSelected ? DevBoxTheme.activeNavBackground : Color.clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isSelected ? DevBoxTheme.activeNavBorder : Color.clear, lineWidth: 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private struct ClipboardDetectionCard: View {
    let suggestion: ClipboardSuggestion
    let onApply: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(DevBoxTheme.accent)
                    Text("剪贴板识别")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(DevBoxTheme.textPrimary)
                }

                Spacer()

                Button("填入", action: onApply)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(DevBoxTheme.accent)
                    .buttonStyle(.plain)
            }

            Text(suggestion.summary)
                .font(.system(size: 11))
                .foregroundColor(DevBoxTheme.textLabel)
                .lineLimit(2)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(DevBoxTheme.clipboardCardBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(DevBoxTheme.borderSubtle, lineWidth: 1)
        )
    }
}

private struct ClipboardEmptyCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "bolt")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(DevBoxTheme.textLabel)
                Text("剪贴板识别")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(DevBoxTheme.textPrimary)
            }
            Text("复制时间戳、JSON 或 URL 后呼出，将自动识别并填入")
                .font(.system(size: 11))
                .foregroundColor(DevBoxTheme.textLabel)
                .lineLimit(2)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(DevBoxTheme.clipboardCardBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(DevBoxTheme.borderSubtle, lineWidth: 1)
        )
    }
}
