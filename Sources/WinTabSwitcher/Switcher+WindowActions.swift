import AppKit
import WinTabSupport
import WinTabSystem

/// Что можно сделать с выбранным окном, не закрывая панель.
extension Switcher {
    func close(_ index: Int) {
        guard let window = single(index) else { return }
        store.close(window)
        reload { [store] in !store.exists(window) }
    }

    func minimize(_ index: Int) {
        guard let window = single(index) else { return }
        store.toggleMinimized(window)
        justTucked = window.minimized ? [] : [window.id]
        view.selected = index
        reload { [store] in store.isMinimized(window) != window.minimized }
    }

    /// Скрывает или показывает всё приложение выбранного окна, как H в системном ⌘+Tab.
    func hide(_ index: Int) {
        guard let window = single(index), let app = NSRunningApplication(processIdentifier: window.pid) else { return }
        if window.hidden {
            app.unhide()
            justTucked = []
        } else {
            app.hide()
            justTucked = Set(windows.filter { $0.pid == window.pid }.map(\.id))
        }
        view.selected = index
        reload { app.isHidden != window.hidden }
    }

    func quit(_ index: Int) {
        guard let window = single(index), let app = NSRunningApplication(processIdentifier: window.pid),
              app.bundleIdentifier != "com.apple.finder" else { return } // Finder система не даёт закрыть
        app.terminate()
        justTucked = Set(windows.filter { $0.pid == window.pid }.map(\.id))
        view.selected = index
        reload(timeout: 5) { app.isTerminated } // приложение может спрашивать про сохранение
    }

    /// Цифра на клавиатуре: выбрать плитку и сразу переключиться.
    func pick(_ index: Int) {
        guard isOpen, view.tiles.indices.contains(index) else { return }
        justTucked = []
        view.selected = index
        commit()
    }

    /// Окно плитки, если это не группа.
    private func single(_ index: Int) -> WindowInfo? {
        guard view.tiles.indices.contains(index), !view.tiles[index].isGroup else { return nil }
        return view.tiles[index].windows[0]
    }

    /// Перечитывает окна, когда действие действительно выполнилось (или вышло время).
    private func reload(timeout: TimeInterval = 1, when done: @escaping @MainActor () -> Bool) {
        reveal()
        waitUntil(timeout: timeout, done) { [weak self] in
            guard let self, isOpen else { return }
            windows = builder.windows(onlyApp: onlyApp)
            if windows.isEmpty { return cancel() }
            refilter(selecting: view.selected) // выделение могли уже передвинуть
        }
    }
}
