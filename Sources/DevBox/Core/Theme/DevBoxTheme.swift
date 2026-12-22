import AppKit
import SwiftUI

enum DevBoxTheme {
    // MARK: - Adaptive Color Helper

    private static func dynamic(lightHex: UInt32, darkHex: UInt32, lightAlpha: CGFloat = 1.0, darkAlpha: CGFloat = 1.0) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            let hex = isDark ? darkHex : lightHex
            let alpha = isDark ? darkAlpha : lightAlpha
            let r = CGFloat((hex >> 16) & 0xFF) / 255.0
            let g = CGFloat((hex >> 8) & 0xFF) / 255.0
            let b = CGFloat(hex & 0xFF) / 255.0
            return NSColor(srgbRed: r, green: g, blue: b, alpha: alpha)
        })
    }

    // MARK: - Surfaces
    static let windowBackground = dynamic(lightHex: 0xFFFFFF, darkHex: 0x0F172A)
    static let headerBackground = dynamic(lightHex: 0xF8FAFC, darkHex: 0x1E293B)
    static let sidebarBackground = dynamic(lightHex: 0xF1F5F9, darkHex: 0x111827)
    static let cardBackground = dynamic(lightHex: 0xF8FAFC, darkHex: 0x1E293B)
    static let inputBackground = dynamic(lightHex: 0xFFFFFF, darkHex: 0x0B1220)
    static let clipboardCardBackground = dynamic(lightHex: 0xFFFFFF, darkHex: 0x1E293B)
    static let secondaryButtonBackground = dynamic(lightHex: 0xF1F5F9, darkHex: 0x334155)

    // MARK: - Borders
    static let borderSubtle = dynamic(lightHex: 0xE2E8F0, darkHex: 0x334155)
    static let borderStrong = dynamic(lightHex: 0xCBD5E1, darkHex: 0x475569)

    // MARK: - Text
    static let textPrimary = dynamic(lightHex: 0x0F172A, darkHex: 0xF8FAFC)
    static let textSecondary = dynamic(lightHex: 0x334155, darkHex: 0xE2E8F0)
    static let textMuted = dynamic(lightHex: 0x475569, darkHex: 0xCBD5E1)
    static let textLabel = dynamic(lightHex: 0x64748B, darkHex: 0x94A3B8)
    static let textHint = dynamic(lightHex: 0x94A3B8, darkHex: 0x64748B)

    // MARK: - Brand & Active States
    static let accent = dynamic(lightHex: 0x2563EB, darkHex: 0x3B82F6)
    static let activeNavBackground = dynamic(lightHex: 0xEFF6FF, darkHex: 0x1E3A8A, darkAlpha: 0.45)
    static let activeNavBorder = dynamic(lightHex: 0xBFDBFE, darkHex: 0x3B82F6, darkAlpha: 0.6)
    static let activeNavText = dynamic(lightHex: 0x1D4ED8, darkHex: 0x93C5FD)

    // MARK: - Status / Telemetry
    static let statusGreen = dynamic(lightHex: 0x10B981, darkHex: 0x34D399)
    static let memoryPillBackground = dynamic(lightHex: 0xECFDF5, darkHex: 0x064E3B, darkAlpha: 0.55)
    static let memoryPillBorder = dynamic(lightHex: 0xA7F3D0, darkHex: 0x059669, darkAlpha: 0.65)
    static let memoryPillText = dynamic(lightHex: 0x047857, darkHex: 0x6EE7B7)

    // MARK: - Semantic Errors / Warnings
    static let errorBackground = dynamic(lightHex: 0xFEF2F2, darkHex: 0x7F1D1D, darkAlpha: 0.35)
    static let errorBorder = dynamic(lightHex: 0xFECACA, darkHex: 0xEF4444, darkAlpha: 0.5)
    static let errorText = dynamic(lightHex: 0xDC2626, darkHex: 0xFCA5A5)

    // MARK: - Window Traffic Lights
    static let trafficClose = Color(red: 1.0, green: 0.373, blue: 0.337)
    static let trafficMinimize = Color(red: 1.0, green: 0.741, blue: 0.180)
    static let trafficExpand = Color(red: 0.153, green: 0.788, blue: 0.247)
}
