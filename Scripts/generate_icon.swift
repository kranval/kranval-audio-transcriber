import AppKit
import Foundation

let output = CommandLine.arguments.dropFirst().first ?? "Resources/kranval-icon.png"
let size = 1024
let bitmap = NSBitmapImageRep(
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

guard let graphics = NSGraphicsContext(bitmapImageRep: bitmap) else {
    fatalError("Unable to create icon graphics context")
}

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = graphics
graphics.imageInterpolation = .high
graphics.shouldAntialias = true

let canvas = NSRect(x: 0, y: 0, width: size, height: size)
let shape = NSBezierPath(roundedRect: canvas.insetBy(dx: 10, dy: 10), xRadius: 220, yRadius: 220)
shape.addClip()

let base = NSGradient(colors: [
    NSColor(calibratedRed: 0.26, green: 0.16, blue: 0.78, alpha: 1),
    NSColor(calibratedRed: 0.05, green: 0.28, blue: 0.82, alpha: 1),
    NSColor(calibratedRed: 0.00, green: 0.63, blue: 0.76, alpha: 1)
])!
base.draw(in: canvas, angle: -25)

// Subtle upper glow.
let glowRect = NSRect(x: 0, y: 500, width: 1024, height: 524)
NSGradient(colors: [
    NSColor(calibratedRed: 0.43, green: 0.32, blue: 0.98, alpha: 0.55),
    NSColor(calibratedRed: 0.04, green: 0.80, blue: 0.86, alpha: 0.12),
    NSColor.clear
])!.draw(in: glowRect, angle: 0)

// Deep central wave gives the mark contrast.
let shadowWave = NSBezierPath()
shadowWave.move(to: NSPoint(x: 0, y: 265))
shadowWave.curve(to: NSPoint(x: 1024, y: 355),
                 controlPoint1: NSPoint(x: 285, y: 405),
                 controlPoint2: NSPoint(x: 700, y: 235))
shadowWave.line(to: NSPoint(x: 1024, y: 0))
shadowWave.line(to: NSPoint(x: 0, y: 0))
shadowWave.close()
NSGradient(colors: [
    NSColor(calibratedRed: 0.03, green: 0.08, blue: 0.42, alpha: 0.93),
    NSColor(calibratedRed: 0.02, green: 0.18, blue: 0.48, alpha: 0.68),
    NSColor(calibratedRed: 0.02, green: 0.36, blue: 0.55, alpha: 0.35)
])!.draw(in: shadowWave, angle: 0)

// Soft bottom ribbon.
let ribbon = NSBezierPath()
ribbon.move(to: NSPoint(x: 0, y: 210))
ribbon.curve(to: NSPoint(x: 1024, y: 330),
             controlPoint1: NSPoint(x: 290, y: 90),
             controlPoint2: NSPoint(x: 690, y: 110))
ribbon.curve(to: NSPoint(x: 1024, y: 205),
             controlPoint1: NSPoint(x: 850, y: 250),
             controlPoint2: NSPoint(x: 935, y: 240))
ribbon.curve(to: NSPoint(x: 0, y: 95),
             controlPoint1: NSPoint(x: 705, y: 4),
             controlPoint2: NSPoint(x: 290, y: 10))
ribbon.close()
NSGradient(colors: [
    NSColor(calibratedRed: 0.02, green: 0.62, blue: 0.78, alpha: 0.48),
    NSColor(calibratedRed: 0.12, green: 0.16, blue: 0.74, alpha: 0.1)
])!.draw(in: ribbon, angle: 0)

// Waveform bars.
let bars: [(CGFloat, CGFloat, CGFloat)] = [
    (190, 160, 76),
    (290, 252, 76),
    (390, 370, 78),
    (492, 250, 76)
]
for (x, height, width) in bars {
    let rect = NSRect(x: x, y: 512 - height / 2, width: width, height: height)
    let path = NSBezierPath(roundedRect: rect, xRadius: width / 2, yRadius: width / 2)
    let barGradient = NSGradient(colors: [
        NSColor(calibratedRed: 0.24, green: 1.0, blue: 0.85, alpha: 1),
        NSColor(calibratedRed: 0.00, green: 0.78, blue: 0.78, alpha: 1)
    ])!
    barGradient.draw(in: path, angle: 90)
}

// Lowercase k monogram.
let font = NSFont.systemFont(ofSize: 485, weight: .bold)
let attributes: [NSAttributedString.Key: Any] = [
    .font: font,
    .foregroundColor: NSColor(calibratedRed: 0.96, green: 0.98, blue: 1.0, alpha: 1)
]
let monogram = NSAttributedString(string: "k", attributes: attributes)
let textSize = monogram.size()
let textPoint = NSPoint(x: 570, y: 258)
let textShadow = NSShadow()
textShadow.shadowColor = NSColor(calibratedWhite: 0.02, alpha: 0.23)
textShadow.shadowBlurRadius = 28
textShadow.shadowOffset = NSSize(width: 0, height: -10)
textShadow.set()
monogram.draw(at: textPoint)

NSGraphicsContext.restoreGraphicsState()

let destination = URL(fileURLWithPath: output)
try FileManager.default.createDirectory(at: destination.deletingLastPathComponent(),
                                        withIntermediateDirectories: true)
guard let png = bitmap.representation(using: .png, properties: [:]) else {
    fatalError("Unable to encode icon PNG")
}
try png.write(to: destination)
print("Created \(destination.path)")
