import AppKit
import SwiftUI

struct CodeTextView: NSViewRepresentable {
    @Binding var text: String
    var isEditable: Bool = true
    var highlightJSON: Bool = false
    var fontSize: CGFloat = 12.5

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSScrollView()
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true
        scrollView.drawsBackground = false
        scrollView.borderType = .noBorder

        let textView = NSTextView()
        textView.isEditable = isEditable
        textView.isSelectable = true
        textView.allowsUndo = true
        textView.isRichText = false
        textView.importsGraphics = false
        textView.usesFindBar = true
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isAutomaticTextReplacementEnabled = false
        textView.isAutomaticSpellingCorrectionEnabled = false
        textView.drawsBackground = false
        textView.textContainerInset = NSSize(width: 8, height: 10)
        textView.font = NSFont.monospacedSystemFont(ofSize: fontSize, weight: .regular)
        textView.autoresizingMask = [.width]
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.textContainer?.widthTracksTextView = true
        textView.delegate = context.coordinator

        scrollView.documentView = textView
        applyText(to: textView, value: text)
        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        guard let textView = scrollView.documentView as? NSTextView else { return }
        textView.isEditable = isEditable
        if textView.string != text {
            let selected = textView.selectedRanges
            applyText(to: textView, value: text)
            if isEditable, let first = selected.first?.rangeValue,
               first.location + first.length <= (textView.string as NSString).length {
                textView.setSelectedRanges(selected, affinity: .downstream, stillSelecting: false)
            }
        } else if highlightJSON {
            applyHighlighting(to: textView)
        }
    }

    private func applyText(to textView: NSTextView, value: String) {
        if highlightJSON {
            textView.textStorage?.setAttributedString(JSONSyntaxHighlighter.highlight(value, fontSize: fontSize))
        } else {
            let attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.monospacedSystemFont(ofSize: fontSize, weight: .regular),
                .foregroundColor: NSColor.labelColor
            ]
            textView.textStorage?.setAttributedString(NSAttributedString(string: value, attributes: attrs))
        }
    }

    private func applyHighlighting(to textView: NSTextView) {
        guard let storage = textView.textStorage else { return }
        let selected = textView.selectedRanges
        let attributed = JSONSyntaxHighlighter.highlight(textView.string, fontSize: fontSize)
        storage.beginEditing()
        storage.setAttributedString(attributed)
        storage.endEditing()
        textView.setSelectedRanges(selected, affinity: .downstream, stillSelecting: false)
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: CodeTextView

        init(_ parent: CodeTextView) {
            self.parent = parent
        }

        func textDidChange(_ notification: Notification) {
            guard let textView = notification.object as? NSTextView else { return }
            let updated = textView.string
            if parent.text != updated {
                parent.text = updated
            }
            if parent.highlightJSON {
                parent.applyHighlighting(to: textView)
            }
        }
    }
}

enum JSONSyntaxHighlighter {
    private static let keyRegex = try? NSRegularExpression(pattern: "\"(\\\\.|[^\"\\\\])*\"(?=\\s*:)")
    private static let stringRegex = try? NSRegularExpression(pattern: "\"(\\\\.|[^\"\\\\])*\"")
    private static let numberRegex = try? NSRegularExpression(pattern: "(?<=[:\\[,\\s])-?\\d+(?:\\.\\d+)?(?:[eE][+-]?\\d+)?")
    private static let boolNullRegex = try? NSRegularExpression(pattern: "\\b(true|false|null)\\b")

    static func highlight(_ source: String, fontSize: CGFloat) -> NSAttributedString {
        let font = NSFont.monospacedSystemFont(ofSize: fontSize, weight: .regular)
        let result = NSMutableAttributedString(
            string: source,
            attributes: [
                .font: font,
                .foregroundColor: NSColor.labelColor
            ]
        )
        guard source.count <= 120_000 else { return result }

        let fullRange = NSRange(location: 0, length: (source as NSString).length)

        let stringColor = NSColor(srgbRed: 0.02, green: 0.59, blue: 0.41, alpha: 1.0)
        let keyColor = NSColor(srgbRed: 0.15, green: 0.39, blue: 0.92, alpha: 1.0)
        let numberColor = NSColor(srgbRed: 0.85, green: 0.47, blue: 0.02, alpha: 1.0)
        let keywordColor = NSColor(srgbRed: 0.58, green: 0.20, blue: 0.92, alpha: 1.0)

        stringRegex?.enumerateMatches(in: source, range: fullRange) { match, _, _ in
            if let range = match?.range {
                result.addAttribute(.foregroundColor, value: stringColor, range: range)
            }
        }

        keyRegex?.enumerateMatches(in: source, range: fullRange) { match, _, _ in
            if let range = match?.range {
                result.addAttribute(.foregroundColor, value: keyColor, range: range)
            }
        }

        numberRegex?.enumerateMatches(in: source, range: fullRange) { match, _, _ in
            if let range = match?.range {
                result.addAttribute(.foregroundColor, value: numberColor, range: range)
            }
        }

        boolNullRegex?.enumerateMatches(in: source, range: fullRange) { match, _, _ in
            if let range = match?.range {
                result.addAttribute(.foregroundColor, value: keywordColor, range: range)
            }
        }

        return result
    }
}
