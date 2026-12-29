import ApplicationServices

/// Всё, что расстановке нужно от окна. В приложении это AXUIElement, в тестах — подставное окно.
@MainActor
protocol ManagedWindow {
    var frame: CGRect? { get }
    func setFrame(_ frame: CGRect)
    func setMinimized(_ minimized: Bool)
}

extension AXUIElement: ManagedWindow {}
