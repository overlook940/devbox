import AppKit
import KeyboardShortcuts

extension KeyboardShortcuts.Name {
    static let toggleMainPanel = Self("toggleMainPanel", default: .init(.space, modifiers: [.option]))
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private lazy var statusMenu: NSMenu = buildMenu()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        setupStatusItem()
        setupGlobalHotkey()
        PanelManager.shared.show()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        PanelManager.shared.show()
        return true
    }

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = item.button {
            let image = NSImage(systemSymbolName: "terminal", accessibilityDescription: "DevBox")
            image?.isTemplate = true
            button.image = image
            button.toolTip = "轻码 DevBox (⌥ Space)"
            button.target = self
            button.action = #selector(statusBarButtonClicked(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        statusItem = item
    }

    private func setupGlobalHotkey() {
        KeyboardShortcuts.onKeyUp(for: .toggleMainPanel) {
            Task { @MainActor in
                PanelManager.shared.toggle()
            }
        }
    }

    @objc private func statusBarButtonClicked(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else {
            PanelManager.shared.toggle()
            return
        }
        if event.type == .rightMouseUp || event.modifierFlags.contains(.control) {
            statusItem?.menu = statusMenu
            statusItem?.button?.performClick(nil)
            statusItem?.menu = nil
        } else {
            PanelManager.shared.toggle()
        }
    }

    private func buildMenu() -> NSMenu {
        let menu = NSMenu()
        let toggleItem = NSMenuItem(title: "打开 / 隐藏 DevBox", action: #selector(togglePanelAction), keyEquivalent: "")
        toggleItem.target = self
        menu.addItem(toggleItem)

        let settingsItem = NSMenuItem(title: "偏好设置…", action: #selector(openSettingsAction), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "退出 DevBox", action: #selector(quitAction), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)
        return menu
    }

    @objc private func togglePanelAction() {
        PanelManager.shared.toggle()
    }

    @objc private func openSettingsAction() {
        PanelManager.shared.openSettings()
    }

    @objc private func quitAction() {
        NSApp.terminate(nil)
    }
}
