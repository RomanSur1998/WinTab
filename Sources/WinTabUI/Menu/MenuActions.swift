import WinTabCore

/// Что может сделать панель из строки меню.
public struct MenuActions {
    public var showAll: () -> Void = {}
    public var toggleDesktop: () -> Void = {}
    public var snap: (SnapZone) -> Void = { _ in }
    public var settings: () -> Void = {}

    public init(showAll: @escaping () -> Void = {}, toggleDesktop: @escaping () -> Void = {},
                snap: @escaping (SnapZone) -> Void = { _ in }, settings: @escaping () -> Void = {}) {
        self.showAll = showAll
        self.toggleDesktop = toggleDesktop
        self.snap = snap
        self.settings = settings
    }
}
