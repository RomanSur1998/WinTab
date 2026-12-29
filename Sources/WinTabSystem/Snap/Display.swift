import AppKit

/// Экран в координатах AX (начало в левом верхнем углу главного экрана).
public struct Display {
    public let id: UInt32
    public let area: CGRect  // без строки меню и Dock
    public let frame: CGRect // весь экран

    @MainActor public static var all: [Display] {
        let primaryHeight = NSScreen.screens.first?.frame.height ?? 0
        return NSScreen.screens.map { screen in
            let v = screen.visibleFrame
            let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber
            func flip(_ r: CGRect) -> CGRect {
                CGRect(x: r.minX, y: primaryHeight - r.maxY, width: r.width, height: r.height)
            }
            return Display(id: number?.uint32Value ?? 0, area: flip(v), frame: flip(screen.frame))
        }
    }
}
