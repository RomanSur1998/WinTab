import AppKit
import WinTabCore

/// Окно, с которым сейчас работают.
public struct FocusedWindow {
    let element: any ManagedWindow
    public let id: CGWindowID
    public let frame: CGRect
    public let screen: Display
}

/// Расстановка окон: клавишами, из меню, перетаскиванием и из Snap Assist.
@MainActor
public final class Snapper {
    private var state: SnapState
    private let save: (SnapState) -> Void
    private let displayList: () -> [Display]
    private let focusedProvider: (() -> FocusedWindow?)?

    /// Пользователь поставил окно в зону (не вызывается для выбора из Snap Assist).
    public var onSnapped: (CGWindowID, SnapZone, Display) -> Void = { _, _, _ in }

    public convenience init() {
        self.init(state: SnapStorage.load(), save: SnapStorage.save, displays: { Display.all }, focused: nil)
    }

    /// Тесты подставляют свои экраны, окна и хранилище.
    init(state: SnapState, save: @escaping (SnapState) -> Void, displays: @escaping () -> [Display],
         focused: (() -> FocusedWindow?)?) {
        self.state = state
        self.save = save
        displayList = displays
        focusedProvider = focused
    }

    /// Активное окно, его рамка и экран, на котором оно стоит.
    public func focused() -> FocusedWindow? {
        if let focusedProvider { return focusedProvider() }
        guard let app = NSWorkspace.shared.frontmostApplication,
              let window = AXUIElement.application(app.processIdentifier, timeout: 0.3).focusedWindow,
              let id = window.windowID, !window.isFullScreen, let frame = window.frame else { return nil }
        let displays = displayList()
        guard let screen = displays.first(where: { $0.area.contains(CGPoint(x: frame.midX, y: frame.midY)) })
                ?? displays.first else { return nil }
        return FocusedWindow(element: window, id: id, frame: frame, screen: screen)
    }

    /// Текущая рамка того же окна — чтобы понять, тащат ли его.
    public func frame(of window: FocusedWindow) -> CGRect? { window.element.frame }

    /// Поставить активное окно сразу в нужную зону (меню и Win+цифры).
    public func snap(to target: SnapZone) {
        guard let window = focused() else { return }
        snap(window, to: target, on: window.screen)
    }

    /// `window.frame` — размер до расстановки: к нему вернёт Win+↓.
    public func snap(_ window: FocusedWindow, to target: SnapZone, on display: Display) {
        if zone(of: window.id, frame: window.frame, area: window.screen.area) == nil { state.original[window.id] = window.frame }
        apply(target, to: window.element, id: window.id, on: display)
        onSnapped(window.id, target, display)
    }

    /// Второе окно, выбранное в Snap Assist.
    public func place(_ window: WindowInfo, in target: SnapZone, on display: Display) {
        if zone(of: window.id, frame: window.frame, area: display.area) == nil { state.original[window.id] = window.frame }
        apply(target, to: window.element, id: window.id, on: display)
    }

    public func perform(_ arrow: SnapArrow) {
        guard let focus = focused() else { return }
        let (window, id, frame, current) = (focus.element, focus.id, focus.frame, focus.screen)
        let displays = displayList()
        let zone = zone(of: id, frame: frame, area: current.area)

        switch SnapMove.next(from: zone, arrow: arrow) {
        case .snap(let target):
            if zone == nil { state.original[id] = frame }
            apply(target, to: window, id: id, on: current)
            onSnapped(id, target, current)
        case .otherScreen(let target):
            let beyond = displays.filter {
                arrow == .left ? $0.area.midX < current.area.minX : $0.area.midX > current.area.maxX
            }
            let nearest = beyond.min { abs($0.area.midX - current.area.midX) < abs($1.area.midX - current.area.midX) }
            if let nearest {
                apply(target, to: window, id: id, on: nearest)
                onSnapped(id, target, nearest)
            }
        case .restore:
            let area = current.area
            window.setFrame(state.original[id] ?? area.insetBy(dx: area.width * 0.18, dy: area.height * 0.14))
            forget(id)
        case .minimize:
            window.setMinimized(true)
        case .none:
            break
        }
    }

    /// Группы из памяти. Окно, которое закрыли или передвинули мышью, из группы выбывает.
    public func groups(among windows: [WindowInfo]) -> [(area: CGRect, windows: [WindowInfo])] {
        let byID = Dictionary(windows.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        for (id, placement) in state.placements {
            if let window = byID[id], !window.minimized, !Snapper.close(window.frame, placement.frame) { forget(id) }
        }
        let displays = displayList()
        return state.memory.groups.compactMap { layout in
            let members = windows.filter { layout[$0.id] != nil } // порядок использования
            guard members.count == layout.count, let screen = state.placements[members[0].id]?.screen,
                  let display = displays.first(where: { $0.id == screen }) else { return nil }
            return (display.area, members)
        }
    }

    private func zone(of id: CGWindowID, frame: CGRect, area: CGRect) -> SnapZone? {
        if let placement = state.placements[id], Snapper.close(frame, placement.frame) { return placement.zone }
        // Окно могли расставить не мы (Rectangle, кнопка разворота).
        return SnapZone.allCases.first { Snapper.close(frame, $0.frame(in: area)) }
    }

    private func apply(_ zone: SnapZone, to window: any ManagedWindow, id: CGWindowID, on display: Display) {
        let target = zone.frame(in: display.area)
        window.setFrame(target)
        // У некоторых окон есть минимальный размер, поэтому запоминаем фактический.
        state.placements[id] = SnapState.Placement(zone: zone, screen: display.id, frame: window.frame ?? target)
        state.memory.place(id, zone: zone, screen: display.id)
        save(state)
    }

    private func forget(_ id: CGWindowID) {
        state.placements[id] = nil
        state.memory.remove(id)
        save(state)
    }

    private static func close(_ a: CGRect, _ b: CGRect, tolerance: CGFloat = 20) -> Bool {
        abs(a.minX - b.minX) <= tolerance && abs(a.minY - b.minY) <= tolerance
            && abs(a.width - b.width) <= tolerance && abs(a.height - b.height) <= tolerance
    }
}
