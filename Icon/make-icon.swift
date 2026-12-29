// Рисует иконку WinTab: swift Icon/make-icon.swift Icon/icon.png
import AppKit

let size = 1024
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8,
                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

func rounded(_ rect: NSRect, _ radius: CGFloat) -> NSBezierPath {
    NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
}

func rgb(_ hex: Int, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat(hex >> 16 & 0xff) / 255, green: CGFloat(hex >> 8 & 0xff) / 255,
            blue: CGFloat(hex & 0xff) / 255, alpha: alpha)
}

func shadowed(blur: CGFloat, y: CGFloat, alpha: CGFloat, _ draw: () -> Void) {
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowBlurRadius = blur
    shadow.shadowOffset = NSSize(width: 0, height: -y)
    shadow.shadowColor = NSColor.black.withAlphaComponent(alpha)
    shadow.set()
    draw()
    NSGraphicsContext.restoreGraphicsState()
}

// Основа по сетке иконок macOS: 824 pt в центре холста.
let base = rounded(NSRect(x: 100, y: 100, width: 824, height: 824), 186)
shadowed(blur: 28, y: 14, alpha: 0.3) { rgb(0x2B59E0).setFill(); base.fill() }
NSGradient(colors: [rgb(0x5AB0FF), rgb(0x3B6FF0), rgb(0x4A3FC4)])!.draw(in: base, angle: -70)

/// Окно-плитка с тремя кнопками macOS.
func window(_ rect: NSRect, opacity: CGFloat) {
    let shape = rounded(rect, 40)
    shadowed(blur: 36, y: 18, alpha: 0.28) { rgb(0xFFFFFF, opacity).setFill(); shape.fill() }
    for (i, color) in [0xFF5F57, 0xFEBC2E, 0x28C840].enumerated() {
        rgb(color).setFill()
        NSBezierPath(ovalIn: NSRect(x: rect.minX + 30 + CGFloat(i) * 38, y: rect.maxY - 54, width: 24, height: 24)).fill()
    }
}

// Выбранная плитка — крупное окно сверху, под ним два окна поменьше («группа»).
let selected = NSRect(x: 222, y: 466, width: 580, height: 336)
window(selected, opacity: 1)
let ring = rounded(selected.insetBy(dx: -24, dy: -24), 62)
ring.lineWidth = 18
rgb(0xFFFFFF, 0.95).setStroke()
ring.stroke()
window(NSRect(x: 198, y: 204, width: 298, height: 198), opacity: 0.72)
window(NSRect(x: 528, y: 204, width: 298, height: 198), opacity: 0.72)

try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
