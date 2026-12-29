import AppKit

/// Значок строки меню: тот же сюжет, что и на иконке, — крупное окно и два под ним.
/// Шаблонное изображение: цвет под тему и подсветку подбирает сама система.
public func menuBarIcon() -> NSImage {
    let image = NSImage(size: NSSize(width: 18, height: 16), flipped: false) { _ in
        NSColor.black.setStroke()
        NSColor.black.setFill()
        let top = NSBezierPath(roundedRect: NSRect(x: 1.5, y: 7.5, width: 15, height: 8), xRadius: 2.5, yRadius: 2.5)
        top.lineWidth = 1.2
        top.stroke()
        NSBezierPath(roundedRect: NSRect(x: 3.5, y: 9.5, width: 11, height: 4), xRadius: 1, yRadius: 1).fill()
        for x: CGFloat in [1, 9.75] {
            NSBezierPath(roundedRect: NSRect(x: x, y: 0.5, width: 7.25, height: 5), xRadius: 1.5, yRadius: 1.5).fill()
        }
        return true
    }
    image.isTemplate = true
    image.accessibilityDescription = "WinTab"
    return image
}
