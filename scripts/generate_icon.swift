import AppKit
import CoreGraphics
import Foundation

let size = 1024
let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: size,
    pixelsHigh: size,
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
)!

NSGraphicsContext.saveGraphicsState()
let nsCtx = NSGraphicsContext(bitmapImageRep: rep)!
NSGraphicsContext.current = nsCtx
let ctx = nsCtx.cgContext
ctx.setAllowsAntialiasing(true)
ctx.setShouldAntialias(true)

// Clear transparent canvas
ctx.clear(CGRect(x: 0, y: 0, width: size, height: size))

let colorSpace = CGColorSpaceCreateDeviceRGB()

// 1. Apple HIG squircle inset
let iconRect = CGRect(x: 100, y: 100, width: 824, height: 824)
let iconPath = CGPath(roundedRect: iconRect, cornerWidth: 185, cornerHeight: 185, transform: nil)

// Outer drop shadow
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -20), blur: 36, color: CGColor(red: 15/255, green: 23/255, blue: 42/255, alpha: 0.35))
ctx.addPath(iconPath)
ctx.setFillColor(CGColor(red: 37/255, green: 99/255, blue: 235/255, alpha: 1))
ctx.fillPath()
ctx.restoreGState()

// 2. Royal blue gradient fill clipped to squircle
ctx.saveGState()
ctx.addPath(iconPath)
ctx.clip()

let gradientColors = [
    CGColor(red: 59/255, green: 130/255, blue: 246/255, alpha: 1), // #3B82F6
    CGColor(red: 37/255, green: 99/255, blue: 235/255, alpha: 1),  // #2563EB
    CGColor(red: 30/255, green: 58/255, blue: 138/255, alpha: 1)   // #1E3A8A
] as CFArray
let gradient = CGGradient(colorsSpace: colorSpace, colors: gradientColors, locations: [0.0, 0.5, 1.0])!
ctx.drawLinearGradient(
    gradient,
    start: CGPoint(x: 512, y: 924),
    end: CGPoint(x: 512, y: 100),
    options: []
)

// Subtle top radial highlight
let highlightColors = [
    CGColor(red: 1, green: 1, blue: 1, alpha: 0.24),
    CGColor(red: 1, green: 1, blue: 1, alpha: 0.0)
] as CFArray
let highlightGradient = CGGradient(colorsSpace: colorSpace, colors: highlightColors, locations: [0.0, 1.0])!
ctx.drawRadialGradient(
    highlightGradient,
    startCenter: CGPoint(x: 512, y: 920),
    startRadius: 20,
    endCenter: CGPoint(x: 512, y: 780),
    endRadius: 520,
    options: []
)
ctx.restoreGState()

// Translucent inner rim stroke
ctx.saveGState()
ctx.addPath(iconPath)
ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.28))
ctx.setLineWidth(3.0)
ctx.strokePath()
ctx.restoreGState()

// 3. Centered dark-glass terminal/toolbox card
let cardRect = CGRect(x: 232, y: 292, width: 560, height: 440)
let cardPath = CGPath(roundedRect: cardRect, cornerWidth: 52, cornerHeight: 52, transform: nil)

ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 24, color: CGColor(red: 15/255, green: 23/255, blue: 42/255, alpha: 0.28))
ctx.addPath(cardPath)
ctx.setFillColor(CGColor(red: 15/255, green: 23/255, blue: 42/255, alpha: 0.36))
ctx.fillPath()
ctx.restoreGState()

ctx.saveGState()
ctx.addPath(cardPath)
ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.22))
ctx.setLineWidth(2.5)
ctx.strokePath()
ctx.restoreGState()

// 4. Three mini traffic light dots in top-left of card
let dotY: CGFloat = 678
let dotR: CGFloat = 13
let dots: [(CGFloat, CGColor)] = [
    (292, CGColor(red: 1.0, green: 95/255, blue: 86/255, alpha: 1)),
    (334, CGColor(red: 1.0, green: 189/255, blue: 46/255, alpha: 1)),
    (376, CGColor(red: 16/255, green: 185/255, blue: 129/255, alpha: 1))
]
for (cx, color) in dots {
    ctx.setFillColor(color)
    ctx.fillEllipse(in: CGRect(x: cx - dotR, y: dotY - dotR, width: dotR * 2, height: dotR * 2))
}

// 5. Bold crisp white ">" chevron + glowing emerald "_" prompt
ctx.saveGState()
ctx.setLineCap(.round)
ctx.setLineJoin(.round)
ctx.setLineWidth(44)
ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.98))

ctx.beginPath()
ctx.move(to: CGPoint(x: 344, y: 556))
ctx.addLine(to: CGPoint(x: 454, y: 468))
ctx.addLine(to: CGPoint(x: 344, y: 380))
ctx.strokePath()

// Glowing emerald underscore
ctx.setShadow(offset: .zero, blur: 18, color: CGColor(red: 16/255, green: 185/255, blue: 129/255, alpha: 0.75))
ctx.setStrokeColor(CGColor(red: 52/255, green: 211/255, blue: 153/255, alpha: 1)) // #34D399
ctx.beginPath()
ctx.move(to: CGPoint(x: 518, y: 380))
ctx.addLine(to: CGPoint(x: 676, y: 380))
ctx.strokePath()
ctx.restoreGState()

NSGraphicsContext.restoreGraphicsState()

let outDir = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent("Assets")
try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)
let outFile = outDir.appendingPathComponent("AppIcon-1024.png")
let pngData = rep.representation(using: .png, properties: [:])!
try pngData.write(to: outFile)
print("Generated: \(outFile.path)")
