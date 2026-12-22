import AppKit
import SwiftUI

@MainActor
final class PanelManager: NSObject, ObservableObject, NSWindowDelegate {
    static let shared = PanelManager()

    let appState = AppState()

    @Published var isPinned: Bool = false

    private var panel: FloatingPanel?
    private var isExpandedSize = false
    private let defaultSize = NSSize(width: 960, height: 620)
    private let expandedSize = NSSize(width: 1160, height: 740)

    private override init() {
        super.init()
    }

    var isVisible: Bool {
        panel?.isVisible ?? false
    }

    func toggle() {
        if isVisible {
            hide()
        } else {
            show()
        }
    }

    func show() {
        let panel = ensurePanel()
        positionOnActiveScreen(panel)
        ClipboardRouter.shared.inspectClipboard(appState: appState)
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
        appState.focusSearchTrigger += 1
    }

    func hide() {
        panel?.orderOut(nil)
    }

    func togglePin() {
        isPinned.toggle()
        panel?.level = isPinned ? .floating : .normal
    }

    nonisolated func windowShouldClose(_ sender: NSWindow) -> Bool {
        Task { @MainActor in
            self.hide()
        }
        return false
    }

    func toggleExpand() {
        guard let panel else { return }
        isExpandedSize.toggle()
        let targetSize = isExpandedSize ? expandedSize : defaultSize
        let center = NSPoint(x: panel.frame.midX, y: panel.frame.midY)
        let newOrigin = NSPoint(
            x: center.x - targetSize.width / 2,
            y: center.y - targetSize.height / 2
        )
        panel.setFrame(NSRect(origin: newOrigin, size: targetSize), display: true, animate: true)
    }

    func openSettings() {
        if !isVisible {
            show()
        }
        appState.showSettings = true
    }

    func copyOutputAndHide() {
        let output = appState.lastOutputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !output.isEmpty else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(output, forType: .string)
        hide()
    }

    private func ensurePanel() -> FloatingPanel {
        if let existing = panel {
            return existing
        }

        let rect = NSRect(origin: .zero, size: defaultSize)
        let newPanel = FloatingPanel(contentRect: rect)
        newPanel.delegate = self
        newPanel.level = isPinned ? .floating : .normal
        newPanel.onCancelEscape = { [weak self] in
            Task { @MainActor in
                self?.hide()
            }
        }

        let rootView = MainContainerView(
            appState: appState,
            panelManager: self
        )
        let hostingView = NSHostingView(rootView: rootView)
        hostingView.safeAreaRegions = []
        hostingView.wantsLayer = true
        hostingView.layer?.backgroundColor = NSColor.clear.cgColor
        newPanel.contentView = hostingView

        self.panel = newPanel
        return newPanel
    }

    private func positionOnActiveScreen(_ panel: FloatingPanel) {
        let mouseLocation = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouseLocation, $0.frame, false) }
            ?? NSScreen.main
            ?? NSScreen.screens.first

        guard let targetScreen = screen else { return }
        let visibleFrame = targetScreen.visibleFrame
        let size = panel.frame.size
        let origin = NSPoint(
            x: visibleFrame.midX - size.width / 2,
            y: visibleFrame.midY - size.height / 2 + 24
        )
        panel.setFrameOrigin(origin)
    }
}
