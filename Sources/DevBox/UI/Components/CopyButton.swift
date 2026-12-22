import AppKit
import SwiftUI

enum PasteboardHelper {
    static func copy(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }
}

struct CopyButton: View {
    let text: String
    var title: String? = "复制"
    var compact: Bool = false
    var onCopied: (() -> Void)? = nil

    @State private var copied = false

    var body: some View {
        Button {
            guard !text.isEmpty else { return }
            PasteboardHelper.copy(text)
            copied = true
            onCopied?()
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 1_200_000_000)
                copied = false
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: copied ? "checkmark" : "doc.on.doc")
                    .font(.system(size: compact ? 11 : 12, weight: .semibold))
                if let title {
                    Text(copied ? "已复制" : title)
                        .font(.system(size: compact ? 11 : 12, weight: .semibold))
                }
            }
            .foregroundColor(copied ? DevBoxTheme.statusGreen : DevBoxTheme.accent)
            .padding(.horizontal, title == nil ? 6 : 10)
            .frame(height: compact ? 24 : 28)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(copied ? DevBoxTheme.memoryPillBackground : DevBoxTheme.activeNavBackground)
            )
        }
        .buttonStyle(.plain)
        .help("复制到剪贴板")
    }
}
