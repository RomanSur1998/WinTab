import AppKit

/// Перевод между координатами AX (ось y вниз) и AppKit (ось y вверх). Формула работает в обе стороны.
@MainActor
func flipped(_ rect: CGRect) -> CGRect {
    let height = NSScreen.screens.first?.frame.height ?? 0
    return CGRect(x: rect.minX, y: height - rect.maxY, width: rect.width, height: rect.height)
}
