import SwiftUI

struct MainContainerView: View {
    @ObservedObject var appState: AppState
    @ObservedObject var panelManager: PanelManager
    @FocusState private var isSearchFocused: Bool

    private let registry = ToolRegistry.shared

    private var filteredTools: [any DevTool] {
        registry.filteredTools(query: appState.searchQuery)
    }

    private var activeTool: any DevTool {
        registry.tool(for: appState.selectedToolId)
            ?? filteredTools.first
            ?? registry.tools[0]
    }

    var body: some View {
        VStack(spacing: 0) {
            CommandHeaderView(
                appState: appState,
                panelManager: panelManager,
                isSearchFocused: $isSearchFocused,
                onSearchSubmit: {
                    if let first = filteredTools.first {
                        appState.selectedToolId = first.id
                    }
                }
            )

            HStack(spacing: 0) {
                SidebarView(appState: appState, tools: filteredTools)

                VStack(spacing: 16) {
                    activeTool.makeView(context: ToolContext(appState: appState))
                        .id(activeTool.id)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

                    WorkspaceKeyboardHintsFooter()
                }
                .padding(.vertical, 20)
                .padding(.horizontal, 24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(DevBoxTheme.windowBackground)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea()
        .background(DevBoxTheme.windowBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(DevBoxTheme.borderStrong, lineWidth: 1)
        )
        .overlay(alignment: .top) {
            if let toast = appState.toastMessage {
                Text(toast)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(DevBoxTheme.accent))
                    .shadow(radius: 6)
                    .padding(.top, 64)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .overlay {
            KeyboardShortcutProxy(
                onFocusSearch: { isSearchFocused = true },
                onSelectDigit: { digit in
                    if let tool = registry.tools.first(where: { $0.shortcutDigit == digit }) {
                        appState.selectedToolId = tool.id
                    }
                },
                onNavigateDelta: { delta in
                    moveSelection(by: delta)
                },
                onCopyAndHide: {
                    panelManager.copyOutputAndHide()
                }
            )
            .frame(width: 0, height: 0)
            .opacity(0.001)
        }
        .onChange(of: appState.focusSearchTrigger) { _, _ in
            isSearchFocused = true
        }
        .sheet(isPresented: $appState.showSettings) {
            SettingsView(appState: appState)
                .frame(width: 500, height: 460)
        }
    }

    private func moveSelection(by delta: Int) {
        let list = filteredTools
        guard !list.isEmpty else { return }
        if let idx = list.firstIndex(where: { $0.id == appState.selectedToolId }) {
            let next = (idx + delta + list.count) % list.count
            appState.selectedToolId = list[next].id
        } else {
            appState.selectedToolId = list[0].id
        }
    }
}

private struct WorkspaceKeyboardHintsFooter: View {
    var body: some View {
        HStack {
            Text("快捷切换：⌘1~⌘6 切换工具 · ⌘K 聚焦搜索 · ⌘⇧C 复制结果并隐藏")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(DevBoxTheme.textLabel)

            Spacer()

            Text("ESC 隐藏至菜单栏")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(DevBoxTheme.textMuted)
        }
        .padding(.horizontal, 14)
        .frame(height: 38)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(DevBoxTheme.headerBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(DevBoxTheme.borderSubtle, lineWidth: 1)
        )
    }
}

private struct KeyboardShortcutProxy: View {
    let onFocusSearch: () -> Void
    let onSelectDigit: (Int) -> Void
    let onNavigateDelta: (Int) -> Void
    let onCopyAndHide: () -> Void

    var body: some View {
        Group {
            Button("") { onFocusSearch() }
                .keyboardShortcut("k", modifiers: .command)
            Button("") { onCopyAndHide() }
                .keyboardShortcut("c", modifiers: [.command, .shift])
            Button("") { onSelectDigit(1) }
                .keyboardShortcut("1", modifiers: .command)
            Button("") { onSelectDigit(2) }
                .keyboardShortcut("2", modifiers: .command)
            Button("") { onSelectDigit(3) }
                .keyboardShortcut("3", modifiers: .command)
            Button("") { onSelectDigit(4) }
                .keyboardShortcut("4", modifiers: .command)
            Button("") { onSelectDigit(5) }
                .keyboardShortcut("5", modifiers: .command)
            Button("") { onSelectDigit(6) }
                .keyboardShortcut("6", modifiers: .command)
            Button("") { onNavigateDelta(-1) }
                .keyboardShortcut(.upArrow, modifiers: .command)
            Button("") { onNavigateDelta(1) }
                .keyboardShortcut(.downArrow, modifiers: .command)
        }
    }
}
