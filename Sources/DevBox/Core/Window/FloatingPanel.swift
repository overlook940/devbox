import AppKit

final class FloatingPanel: NSPanel {
    var onCancelEscape: (() -> Void)?

    init(contentRect: NSRect) {
        super.init(
            contentRect: contentRect,
            styleMask: [.nonactivatingPanel, .titled, .resizable, .closable, .miniaturizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )

        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        isFloatingPanel = true
        hidesOnDeactivate = false
        isMovable = true
        isMovableByWindowBackground = true
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
        titlebarSeparatorStyle = .none
        let tb = NSToolbar(identifier: "DevBoxHeader")
        tb.showsBaselineSeparator = false
        toolbar = tb
        toolbarStyle = .unified
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        minSize = NSSize(width: 820, height: 540)
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    override func cancelOperation(_ sender: Any?) {
        onCancelEscape?()
    }

    override func sendEvent(_ event: NSEvent) {
        if event.type == .keyDown && event.keyCode == 53 && attachedSheet == nil {
            onCancelEscape?()
            return
        }
        super.sendEvent(event)
    }
}
