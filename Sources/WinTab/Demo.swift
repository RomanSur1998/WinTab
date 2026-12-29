import AppKit
import WinTabSwitcher
import WinTabSystem

/// Рисует панель с выдуманными окнами в PNG — проверка раскладки без системных разрешений.
@MainActor
func renderDemo(to path: String) {
    let area = CGRect(x: 0, y: 0, width: 1600, height: 1000)
    func window(_ id: CGWindowID, _ title: String, _ frame: CGRect) -> WindowInfo {
        WindowInfo(id: id, pid: 0, element: AXUIElementCreateSystemWide(), title: title, app: title, hidden: false, space: nil,
                   icon: NSImage(named: NSImage.applicationIconName), frame: frame, minimized: false)
    }
    let left = window(1, "Редактор", CGRect(x: 0, y: 0, width: 800, height: 1000))
    let right = window(2, "Браузер", CGRect(x: 800, y: 0, width: 800, height: 1000))
    let tiles = [Tile(windows: [left], area: nil), Tile(windows: [left, right], area: area),
                 Tile(windows: [right], area: nil), Tile(windows: [window(3, "Терминал с очень длинным названием окна", area)], area: nil),
                 Tile(windows: [window(4, "Почта", area)], area: nil), Tile(windows: [window(5, "Заметки", area)], area: nil)]
    let view = SwitcherView()
    view.showsHints = true
    let size = view.layout(tiles: tiles, screen: NSSize(width: 1200, height: 800))
    view.frame = NSRect(origin: .zero, size: size)
    view.selected = 1
    guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
    let box = NSBox(frame: view.bounds)
    box.boxType = .custom
    box.borderWidth = 0
    box.contentViewMargins = .zero
    box.fillColor = .windowBackgroundColor
    box.contentView = view
    box.cacheDisplay(in: box.bounds, to: rep)
    try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
}
