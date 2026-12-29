import AppKit

/// Действия над отдельными окнами.
extension WindowStore {
    /// Окна передаются сверху вниз; поднимаем с нижнего, чтобы первое оказалось в фокусе.
    public func focus(_ windows: [WindowInfo]) {
        for window in windows.reversed() {
            let app = NSRunningApplication(processIdentifier: window.pid)
            if window.hidden { app?.unhide() }
            if window.minimized { window.element.setMinimized(false) }
            Spaces.bringToFront(pid: window.pid, window: window.id)
            window.element.makeMain()
            AXUIElement.application(window.pid).makeFrontmost()
            app?.activate()
            window.element.raise()
            touch(window.id)
        }
    }

    public func toggleMinimized(_ window: WindowInfo) {
        window.element.setMinimized(!window.minimized)
    }

    public func close(_ window: WindowInfo) {
        window.element.close()
    }

    /// false — окно уничтожено.
    public func exists(_ window: WindowInfo) -> Bool {
        window.element.windowID != nil
    }

    /// Текущее состояние окна, а не то, что было при сборе списка.
    public func isMinimized(_ window: WindowInfo) -> Bool {
        window.element.isMinimized
    }
}
