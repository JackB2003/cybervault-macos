import AppKit

let size = 1024
let image = NSImage(size: NSSize(width: size, height: size))
image.lockFocus()

let ctx = NSGraphicsContext.current!.cgContext

// Background: dark cyberpunk gradient
let bgColors = [
    NSColor(red: 0x0A/255.0, green: 0x00/255.0, blue: 0x14/255.0, alpha: 1).cgColor,
    NSColor(red: 0x1A/255.0, green: 0x09/255.0, blue: 0x30/255.0, alpha: 1).cgColor
]
let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: bgColors as CFArray, locations: [0, 1])!
ctx.drawLinearGradient(gradient, start: CGPoint(x: 0, y: size), end: CGPoint(x: size, y: 0), options: [])

// Neon border ring
let ringRect = CGRect(x: 90, y: 90, width: CGFloat(size) - 180, height: CGFloat(size) - 180)
let ringPath = NSBezierPath(roundedRect: ringRect, xRadius: 200, yRadius: 200)
ctx.setStrokeColor(NSColor(red: 0, green: 1, blue: 0.976, alpha: 0.9).cgColor)
ctx.setLineWidth(14)
ctx.setShadow(offset: .zero, blur: 40, color: NSColor(red: 0, green: 1, blue: 0.976, alpha: 1).cgColor)
ringPath.lineWidth = 14
ringPath.stroke()

// Lock glyph
ctx.setShadow(offset: .zero, blur: 60, color: NSColor(red: 1, green: 0.13, blue: 0.47, alpha: 1).cgColor)
if let lock = NSImage(systemSymbolName: "lock.fill", accessibilityDescription: nil) {
    let baseConfig = NSImage.SymbolConfiguration(pointSize: 460, weight: .bold)
    let colorConfig = NSImage.SymbolConfiguration(paletteColors: [NSColor(red: 1, green: 0.13, blue: 0.47, alpha: 1)])
    let config = baseConfig.applying(colorConfig)
    let lockConfigured = lock.withSymbolConfiguration(config) ?? lock
    let lockSize = lockConfigured.size
    let origin = CGPoint(x: (CGFloat(size) - lockSize.width) / 2, y: (CGFloat(size) - lockSize.height) / 2 - 20)
    let rect = CGRect(origin: origin, size: lockSize)
    lockConfigured.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1)
}

image.unlockFocus()

guard let tiff = image.tiffRepresentation,
      let rep = NSBitmapImageRep(data: tiff),
      let png = rep.representation(using: .png, properties: [:]) else {
    fatalError("Failed to render icon")
}

let outputPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon_1024.png"
try png.write(to: URL(fileURLWithPath: outputPath))
print("Wrote \(outputPath)")
