import AppKit

/// Слой с плитками: рисуется редко, выделение двигается под ним без перерисовки.
final class Canvas: NSView {
    var paint: () -> Void = {}
    override var isFlipped: Bool { true }
    override func draw(_ dirtyRect: NSRect) { paint() }
    override func hitTest(_ point: NSPoint) -> NSView? { nil } // мышь обрабатывает SwitcherView
}
