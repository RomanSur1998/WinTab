import CoreGraphics

/// Распознаёт свайп тремя пальцами. Обе координаты измеряются в долях ширины трекпада,
/// чтобы равное движение пальцев по горизонтали и вертикали давало равные числа.
public struct SwipeRecognizer {
    public enum Action: Equatable {
        case open(backward: Bool)
        case drag(CGVector) // путь пальцев в долях ширины трекпада, y вверх
        case commit
        case showDesktop    // свайп вниз при закрытой панели
        case restoreDesktop // свайп вверх
    }

    private enum State { case idle, tracking, open, ignored }
    private var state = State.idle
    private var last: [Int: CGPoint] = [:]
    private var travel = CGVector.zero
    private let openDistance: CGFloat = 0.05, verticalDistance: CGFloat = 0.08
    public init() {}

    public var isOpen: Bool { state == .open }

    /// Забыть текущий жест, например если панель закрыли клавишей Esc.
    public mutating func reset() {
        if state == .open { state = .ignored }
    }

    /// `touches` — пальцы, лежащие на трекпаде прямо сейчас.
    public mutating func update(_ touches: [Int: CGPoint]) -> [Action] {
        if touches.count < 2 { // пальцы подняты
            let wasOpen = state == .open
            state = .idle
            last = [:]
            travel = .zero
            return wasOpen ? [.commit] : []
        }

        let common = touches.keys.filter { last[$0] != nil }
        var delta = CGVector.zero
        for id in common {
            delta.dx += (touches[id]!.x - last[id]!.x) / CGFloat(common.count)
            delta.dy += (touches[id]!.y - last[id]!.y) / CGFloat(common.count)
        }
        last = touches

        switch state {
        case .idle:
            if touches.count == 3 { state = .tracking; travel = .zero }
            return []
        case .ignored:
            return []
        case .tracking:
            guard touches.count == 3 else { state = .ignored; return [] }
            travel.dx += delta.dx
            travel.dy += delta.dy
            if abs(travel.dy) > verticalDistance, abs(travel.dy) > abs(travel.dx) * 1.5 {
                state = .ignored // одно действие на жест
                return [travel.dy < 0 ? .showDesktop : .restoreDesktop]
            }
            guard abs(travel.dx) > openDistance, abs(travel.dx) > abs(travel.dy) else { return [] }
            state = .open
            let backward = travel.dx < 0
            travel = .zero
            return [.open(backward: backward)]
        case .open:
            guard touches.count == 3 else { return [] }
            return delta == .zero ? [] : [.drag(delta)]
        }
    }
}
