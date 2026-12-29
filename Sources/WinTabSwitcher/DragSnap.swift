import AppKit
import WinTabCore
import WinTabSupport
import WinTabSystem

/// Расстановка перетаскиванием окна к краю экрана с подсветкой будущей зоны.
/// События мыши только читаются: само окно тащит система.
@MainActor
public final class DragSnap {
    private let snapper: Snapper
    private let preview = DragSnap.makePreview()
    private var window: FocusedWindow? // окно в начале перетаскивания
    private var looked = false
    private var target: (zone: SnapZone, display: Display)?
    private var monitor: Any?

    public init(snapper: Snapper) {
        self.snapper = snapper
    }

    public func start() {
        guard monitor == nil else { return }
        monitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .leftMouseDragged, .leftMouseUp]) { [weak self] in self?.handle($0) }
    }

    private func handle(_ event: NSEvent) {
        switch event.type {
        case .leftMouseDown: reset()
        case .leftMouseDragged: dragged()
        default: drop()
        }
    }

    private func dragged() {
        guard Pref.bool(Pref.dragSnap) else { return }
        if !looked {
            looked = true
            window = snapper.focused()
        }
        guard let window else { return }
        let mouse = NSEvent.mouseLocation
        let point = flipped(CGRect(origin: mouse, size: .zero)).origin
        // Рамку окна спрашиваем только у края: запросы к чужому приложению не бесплатны.
        // Окно тащат, если оно сменило место, но не размер.
        guard let display = Display.all.first(where: { $0.frame.insetBy(dx: -1, dy: -1).contains(point) }),
              let zone = DragEdge.zone(at: point, screen: display.frame),
              let now = snapper.frame(of: window),
              now.origin != window.frame.origin, now.size == window.frame.size else {
            target = nil
            preview.orderOut(nil)
            return
        }
        target = (zone, display)
        preview.setFrame(flipped(zone.frame(in: display.area)).insetBy(dx: 6, dy: 6), display: true)
        preview.orderFrontRegardless()
    }

    private func drop() {
        if let window, let target {
            // Даём системе закончить перетаскивание, иначе она вернёт окно под указатель.
            // Уведомления о конце перетаскивания чужого окна у macOS нет, поэтому здесь пауза.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
                self?.snapper.snap(window, to: target.zone, on: target.display)
            }
        }
        reset()
    }

    private func reset() {
        window = nil
        looked = false
        target = nil
        preview.orderOut(nil)
    }

    private static func makePreview() -> NSPanel {
        let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .transient]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        let box = NSBox()
        box.boxType = .custom
        box.cornerRadius = 14
        box.borderWidth = 2
        box.borderColor = .controlAccentColor
        box.fillColor = NSColor.controlAccentColor.withAlphaComponent(0.2)
        panel.contentView = box
        return panel
    }
}
