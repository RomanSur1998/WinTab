import AppKit
import WinTabCore

/// Читает касания трекпада (только чтение, события не меняются).
@MainActor
final class Trackpad {
    var onAction: (SwipeRecognizer.Action) -> Void = { _ in }
    private var recognizer = SwipeRecognizer()
    private lazy var tap = EventTap { [unowned self] _, event in
        handle(event)
        return false
    }
    private var ids: [NSObject: Int] = [:]
    private var nextID = 0

    func start() -> Bool {
        tap.start(mask: CGEventMask(1) << NSEvent.EventType.gesture.rawValue, options: .listenOnly)
    }

    var isSwiping: Bool { recognizer.isOpen }
    func reset() { recognizer.reset() }

    private func handle(_ event: CGEvent) {
        guard let nsEvent = NSEvent(cgEvent: event), nsEvent.type == .gesture else { return }
        let all = nsEvent.allTouches()
        guard !all.isEmpty else { return } // прочие жесты без касаний

        var touches: [Int: CGPoint] = [:]
        for touch in all where !touch.isResting && !touch.phase.contains(.ended) && !touch.phase.contains(.cancelled) {
            guard let key = touch.identity as? NSObject else { continue }
            if ids[key] == nil { ids[key] = nextID; nextID += 1 }
            let size = touch.deviceSize, position = touch.normalizedPosition
            let aspect = size.width > 0 ? size.height / size.width : 0.65
            touches[ids[key]!] = CGPoint(x: position.x, y: position.y * aspect)
        }
        if touches.isEmpty { ids = [:] }

        for action in recognizer.update(touches) {
            DispatchQueue.main.async { [weak self] in self?.onAction(action) }
        }
    }
}
