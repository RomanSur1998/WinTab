import AppKit

/// Список окон в порядке последнего использования (MRU) и действия над ними.
@MainActor
public final class WindowStore {
    public init() {}

    /// Первым идёт самое свежее окно.
    private var mru: [CGWindowID] = []
    private var timer: Timer?
    private var discovery = WindowDiscovery()
    var lastDesktopCommand: (shown: Bool, time: Date)?

    public func startTracking() {
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { [weak self] _ in MainActor.assumeIsolated { self?.noteFocused() } }
        // Переключения между окнами одного приложения не дают уведомления об активации.
        timer = Timer.scheduledTimer(withTimeInterval: 0.4, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.noteFocused() }
        }
    }

    func touch(_ id: CGWindowID) {
        mru.removeAll { $0 == id }
        mru.insert(id, at: 0)
    }

    private func noteFocused() {
        guard let app = NSWorkspace.shared.frontmostApplication,
              let id = AXUIElement.application(app.processIdentifier, timeout: 0.1).focusedWindow?.windowID,
              mru.first != id else { return }
        touch(id)
    }

    /// Все окна: текущий и другие столы, свёрнутые и скрытые, в MRU-порядке.
    public func list() -> [WindowInfo] {
        noteFocused()
        let zOrder = Dictionary(WindowServer.onScreenOrder().enumerated().map { ($1, $0) },
                                uniquingKeysWith: { _, last in last })
        let known = discovery.systemWindows()
        let spaceNumbers = Spaces.numbers()

        var result: [WindowInfo] = []
        for app in NSWorkspace.shared.runningApplications where app.activationPolicy == .regular {
            let pid = app.processIdentifier
            for (id, window) in discovery.elements(pid: pid, known: known[pid] ?? []) where window.isUserWindow {
                let minimized = window.isMinimized
                var space: Int?
                if zOrder[id] == nil, !minimized, !app.isHidden {
                    guard let first = Spaces.of(id).first else { continue } // невидимое служебное окно
                    space = spaceNumbers[first]
                }
                let name = app.localizedName ?? ""
                let title = window.title
                result.append(WindowInfo(
                    id: id, pid: pid, element: window, title: title.isEmpty ? name : title, app: name,
                    hidden: app.isHidden, space: space, icon: app.icon,
                    frame: window.frame ?? .zero, minimized: minimized))
            }
        }
        return sorted(result, zOrder: zOrder)
    }

    /// Сначала по давности использования, незнакомые окна — по глубине на экране.
    private func sorted(_ windows: [WindowInfo], zOrder: [CGWindowID: Int]) -> [WindowInfo] {
        let rank = Dictionary(mru.enumerated().map { ($1, $0) }, uniquingKeysWith: { a, _ in a })
        func key(_ w: WindowInfo) -> (Int, Int, CGWindowID) {
            (rank[w.id] ?? Int.max, zOrder[w.id] ?? Int.max, w.id)
        }
        return windows.sorted { key($0) < key($1) }
    }
}
