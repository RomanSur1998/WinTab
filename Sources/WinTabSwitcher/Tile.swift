import AppKit
import WinTabSystem

/// Плитка переключателя: одно окно или целая Snap-группа.
public struct Tile {
    public let windows: [WindowInfo]
    public let area: CGRect? // не nil только для группы: область экрана для мини-раскладки
    public init(windows: [WindowInfo], area: CGRect?) {
        self.windows = windows
        self.area = area
    }

    var isGroup: Bool { area != nil }
    var title: String { isGroup ? "Группа (\(windows.count))" : windows[0].title }
}
