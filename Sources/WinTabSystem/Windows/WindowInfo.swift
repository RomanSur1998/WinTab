import AppKit

public struct WindowInfo {
    public let id: CGWindowID
    public let pid: pid_t
    public let element: AXUIElement
    public let title: String
    public let app: String
    public let hidden: Bool         // приложение скрыто через Cmd+H
    public let space: Int?          // номер стола, если окно не на текущем
    public let icon: NSImage?
    public let frame: CGRect        // координаты AX: начало в левом верхнем углу
    public let minimized: Bool

    public init(id: CGWindowID, pid: pid_t, element: AXUIElement, title: String, app: String, hidden: Bool,
                space: Int?, icon: NSImage?, frame: CGRect, minimized: Bool) {
        self.id = id
        self.pid = pid
        self.element = element
        self.title = title
        self.app = app
        self.hidden = hidden
        self.space = space
        self.icon = icon
        self.frame = frame
        self.minimized = minimized
    }
}
