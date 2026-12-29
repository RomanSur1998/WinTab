import AppKit
import WinTabCore
import WinTabSystem

public final class SwitcherView: NSView {
    private(set) var tiles: [Tile] = []
    private var geometry = SwitcherLayout()
    var frames: [NSRect] { geometry.frames }
    var thumbnails: [CGWindowID: CGImage] = [:] { didSet { canvas.needsDisplay = true } }
    public var selected = 0 { didSet { moveSelection(animated: oldValue != selected) } }
    private let canvas = Canvas()
    private let selection = NSBox() // подложка выделения
    var onClick: (Int) -> Void = { _ in }
    var onClose: (Int) -> Void = { _ in }
    var onMinimize: (Int) -> Void = { _ in }
    /// Текст поиска; nil — поиск выключен. Задаётся до вызова layout.
    var query: String?
    var preferredThumbHeight: CGFloat = 160
    var onHover: (Int) -> Void = { _ in }
    var hovered: Int?
    /// Кнопки и номера на плитках; в Snap Assist они не нужны.
    var showsControls = true
    /// Строка с клавишами внизу панели. Задаётся до вызова layout.
    public var showsHints = false

    public override var isFlipped: Bool { true }

    public override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        selection.boxType = .custom
        selection.cornerRadius = 16
        selection.borderWidth = 2
        selection.borderColor = .controlAccentColor
        selection.fillColor = NSColor.labelColor.withAlphaComponent(0.13)
        selection.isHidden = true
        canvas.wantsLayer = true
        canvas.autoresizingMask = [.width, .height]
        canvas.paint = { [weak self] in self?.paintTiles() }
        addSubview(selection)
        addSubview(canvas)
    }

    required init?(coder: NSCoder) { fatalError("не используется") }

    /// Считает раскладку и возвращает нужный размер панели.
    public func layout(tiles: [Tile], screen: NSSize) -> NSSize {
        self.tiles = tiles
        hovered = nil
        selection.isHidden = true
        geometry = SwitcherLayout(sizes: tiles.map { $0.area?.size ?? $0.windows[0].frame.size },
                                  screen: screen, preferredThumbHeight: preferredThumbHeight, searching: query != nil,
                                  hints: showsHints)
        canvas.needsDisplay = true
        return geometry.size
    }

    func neighbor(rowStep: Int) -> Int { geometry.neighbor(of: selected, rowStep: rowStep) }

    func clampedNeighbor(dx: Int, dy: Int) -> Int { geometry.clampedNeighbor(of: selected, dx: dx, dy: dy) }

    var tileFrames: [CGRect] { frames }

    private func moveSelection(animated: Bool) {
        guard frames.indices.contains(selected) else { return }
        let target = frames[selected].insetBy(dx: -1, dy: -1)
        let glide = animated && !selection.isHidden // первое появление — без анимации
        selection.isHidden = false
        NSAnimationContext.runAnimationGroup { context in
            context.duration = glide ? 0.11 : 0
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            selection.animator().frame = target
        }
    }

    func closeRect(_ i: Int) -> NSRect {
        NSRect(x: frames[i].minX + 4, y: frames[i].minY + 4, width: 22, height: 22) // слева, как в macOS
    }

    func minimizeRect(_ i: Int) -> NSRect { closeRect(i).offsetBy(dx: 26, dy: 0) }

    public override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: .zero,
            options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
    }

    private func index(at event: NSEvent) -> Int? {
        let point = convert(event.locationInWindow, from: nil)
        return frames.firstIndex { $0.contains(point) }
    }

    public override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    private func hover(_ index: Int?) {
        guard index != hovered else { return }
        hovered = index
        canvas.needsDisplay = true
    }

    public override func mouseMoved(with event: NSEvent) {
        hover(index(at: event))
        if let hovered { onHover(hovered) } // как в системном переключателе
    }
    /// Средняя кнопка закрывает окно, как вкладку в браузере.
    public override func otherMouseDown(with event: NSEvent) {
        guard showsControls, event.buttonNumber == 2, let i = index(at: event) else { return }
        onClose(i)
    }
    public override func mouseExited(with event: NSEvent) { hover(nil) }
    public override func mouseDown(with event: NSEvent) {
        guard let i = index(at: event) else { return }
        let point = convert(event.locationInWindow, from: nil)
        if showsControls, !tiles[i].isGroup, closeRect(i).contains(point) {
            onClose(i)
        } else if showsControls, !tiles[i].isGroup, minimizeRect(i).contains(point) {
            onMinimize(i)
        } else {
            onClick(i)
        }
    }
}
