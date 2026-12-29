import AppKit
import WinTabCore
import WinTabSupport

/// Переводит клавиатуру, прокрутку и жесты в команды.
/// Поглощая Command+Tab, заменяем системный переключатель, пока приложение запущено.
@MainActor
public final class InputController {
    public var onCommand: (Command) -> Void = { _ in }
    private var session = SwitcherSession()
    private let trackpad = Trackpad()
    private var smoother = Pointer.Smoother()
    private lazy var keyboard = EventTap { [unowned self] type, event in handle(type, event) }

    public init() {
        trackpad.onAction = { [weak self] in self?.perform($0) }
    }

    public func start() -> Bool {
        let mask = (1 << CGEventType.keyDown.rawValue) | (1 << CGEventType.flagsChanged.rawValue)
            | (1 << CGEventType.scrollWheel.rawValue)
        guard keyboard.start(mask: CGEventMask(mask), options: .defaultTap) else { return false }
        if !trackpad.start() { writeLog("жесты трекпада недоступны") }
        return true
    }

    /// Открыть панель мышью: остаётся на экране до выбора или Esc.
    public func openSticky() {
        guard keyboard.isRunning else { return }
        emit(session.openSticky())
    }

    /// Переключатель сообщает, что панель закрылась.
    public func switcherDidClose() {
        session.finish()
        trackpad.reset()
    }

    /// Работа с окнами уходит в очередь, чтобы система не отключила перехватчик по таймауту.
    private func emit(_ commands: [Command]) {
        for command in commands {
            DispatchQueue.main.async { [weak self] in self?.onCommand(command) }
        }
    }

    private func handle(_ type: CGEventType, _ event: CGEvent) -> Bool {
        switch type {
        case .scrollWheel:
            guard session.isActive else { return false }
            handleScroll(event)
            return true
        case .flagsChanged:
            emit(session.modifiersChanged(Modifiers(event.flags)))
            return false
        default:
            let result = session.keyDown(KeyPress(event), bindings: Pref.keyBindings)
            emit(result.commands)
            return result.consumed
        }
    }

    /// Прокрутка двумя пальцами двигает выделение, пока панель открыта.
    private func handleScroll(_ event: CGEvent) {
        // Когда из трёх пальцев остаётся два, система шлёт прокрутку — её пропускаем,
        // как и инерцию после отрыва.
        guard !trackpad.isSwiping, let e = NSEvent(cgEvent: event), e.momentumPhase.isEmpty else { return }
        // Выделение идёт за пальцами при любой настройке направления прокрутки.
        let sign: CGFloat = e.isDirectionInvertedFromDevice ? 1 : -1
        let x = sign * e.scrollingDeltaX, y = sign * e.scrollingDeltaY
        if e.hasPreciseScrollingDeltas {
            let gain = 4 * Pref.number(Pref.speed)
            emit([.drag(dx: x * gain, dy: y * gain)])
        } else if x != 0 || y != 0 { // колесо мыши: щелчок — один шаг
            emit([.slide(dx: x > 0 ? 1 : (x < 0 ? -1 : 0), dy: y > 0 ? 1 : (y < 0 ? -1 : 0))])
        }
    }

    private func perform(_ action: SwipeRecognizer.Action) {
        switch action {
        case .open, .drag, .commit: guard Pref.bool(Pref.swipeSwitch) else { return }
        case .showDesktop, .restoreDesktop: guard Pref.bool(Pref.swipeDesktop) else { return }
        }
        switch action {
        // Клавиши не держим: выбор происходит при отрыве пальцев.
        case .open:
            smoother.reset()
            emit(session.openSticky())
        case .drag(let raw):
            guard session.isActive else { return }
            let move = smoother.smooth(raw)
            // Ширина трекпада — 2500 точек панели на единицу скорости.
            let gain = 2500 * Pref.number(Pref.speed) * Pointer.acceleration(hypot(move.dx, move.dy))
            emit([.drag(dx: move.dx * gain, dy: -move.dy * gain)])
        case .commit: emit(session.release())
        case .showDesktop: if !session.isActive { emit([.showDesktop]) }
        case .restoreDesktop: if !session.isActive { emit([.restoreDesktop]) }
        }
    }
}
