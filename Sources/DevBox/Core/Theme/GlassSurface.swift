import AppKit
import SwiftUI

struct VisualEffectView: NSViewRepresentable {
    var material: NSVisualEffectView.Material
    var blendingMode: NSVisualEffectView.BlendingMode = .behindWindow
    var state: NSVisualEffectView.State = .active
    var cornerRadius: CGFloat = 0

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = state
        view.wantsLayer = true
        if cornerRadius > 0 {
            view.layer?.cornerRadius = cornerRadius
            view.layer?.masksToBounds = true
        }
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {
        view.material = material
        view.blendingMode = blendingMode
        view.state = state
        if cornerRadius > 0 {
            view.layer?.cornerRadius = cornerRadius
            view.layer?.masksToBounds = true
        }
    }
}

struct GlassWindowBackground: View {
    var cornerRadius: CGFloat = 16

    var body: some View {
        ZStack {
            VisualEffectView(
                material: .underWindowBackground,
                blendingMode: .behindWindow,
                state: .active,
                cornerRadius: cornerRadius
            )
            DevBoxTheme.windowBackground
        }
    }
}

private struct GlassPanelModifier: ViewModifier {
    var cornerRadius: CGFloat
    var tint: Color?
    var interactive: Bool

    func body(content: Content) -> some View {
        if #available(macOS 26.0, *) {
            let base: Glass = {
                var g = Glass.regular
                if let tint { g = g.tint(tint) }
                if interactive { g = g.interactive(true) }
                return g
            }()
            content.glassEffect(base, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        } else {
            content
                .background(
                    ZStack {
                        VisualEffectView(
                            material: .sidebar,
                            blendingMode: .behindWindow,
                            state: .active,
                            cornerRadius: cornerRadius
                        )
                        if let tint {
                            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                                .fill(tint)
                        }
                    }
                )
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .stroke(DevBoxTheme.glassHighlightBorder, lineWidth: 1)
                )
        }
    }
}

private struct GlassCapsuleModifier: ViewModifier {
    var tint: Color?
    var interactive: Bool

    func body(content: Content) -> some View {
        if #available(macOS 26.0, *) {
            let base: Glass = {
                var g = Glass.regular
                if let tint { g = g.tint(tint) }
                if interactive { g = g.interactive(true) }
                return g
            }()
            content.glassEffect(base, in: Capsule())
        } else {
            content
                .background(
                    ZStack {
                        VisualEffectView(
                            material: .popover,
                            blendingMode: .behindWindow,
                            state: .active
                        )
                        if let tint {
                            Capsule().fill(tint)
                        }
                    }
                )
                .clipShape(Capsule())
                .overlay(
                    Capsule().stroke(DevBoxTheme.glassHighlightBorder, lineWidth: 1)
                )
        }
    }
}

extension View {
    func devboxGlassSurface(cornerRadius: CGFloat = 14, tint: Color? = nil, interactive: Bool = false) -> some View {
        modifier(GlassPanelModifier(cornerRadius: cornerRadius, tint: tint, interactive: interactive))
    }

    func devboxGlassCapsule(tint: Color? = nil, interactive: Bool = false) -> some View {
        modifier(GlassCapsuleModifier(tint: tint, interactive: interactive))
    }
}
