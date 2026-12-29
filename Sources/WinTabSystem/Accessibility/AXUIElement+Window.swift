import AppKit

/// Типизированная обёртка над Accessibility API: приведения типов CoreFoundation живут только здесь.
extension AXUIElement {
    /// `timeout` не даёт зависшему приложению повесить WinTab.
    static func application(_ pid: pid_t, timeout: Float? = nil) -> AXUIElement {
        let app = AXUIElementCreateApplication(pid)
        if let timeout { AXUIElementSetMessagingTimeout(app, timeout) }
        return app
    }

    // MARK: Чтение

    private func value(_ attribute: String) -> AnyObject? {
        var value: AnyObject?
        return AXUIElementCopyAttributeValue(self, attribute as CFString, &value) == .success ? value : nil
    }

    private func element(_ attribute: String) -> AXUIElement? {
        guard let value = value(attribute), CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        return (value as! AXUIElement)
    }

    var focusedWindow: AXUIElement? { element(kAXFocusedWindowAttribute) }
    var windows: [AXUIElement] { value(kAXWindowsAttribute) as? [AXUIElement] ?? [] }
    var title: String { value(kAXTitleAttribute) as? String ?? "" }
    var isMinimized: Bool { value(kAXMinimizedAttribute) as? Bool ?? false }
    var isFullScreen: Bool { value("AXFullScreen") as? Bool ?? false }

    /// Обычное окно или диалог, а не всплывающая панель и не служебный элемент.
    var isUserWindow: Bool {
        let subrole = value(kAXSubroleAttribute) as? String
        return subrole == kAXStandardWindowSubrole || subrole == kAXDialogSubrole
    }

    var windowID: CGWindowID? {
        var id: CGWindowID = 0
        return _AXUIElementGetWindow(self, &id) == .success && id != 0 ? id : nil
    }

    /// Положение и размер окна в координатах AX.
    var frame: CGRect? {
        var origin = CGPoint.zero, size = CGSize.zero
        guard let p = value(kAXPositionAttribute), let s = value(kAXSizeAttribute) else { return nil }
        AXValueGetValue(p as! AXValue, .cgPoint, &origin)
        AXValueGetValue(s as! AXValue, .cgSize, &size)
        return CGRect(origin: origin, size: size)
    }

    // MARK: Изменение

    private func set(_ attribute: String, _ value: CFTypeRef) {
        AXUIElementSetAttributeValue(self, attribute as CFString, value)
    }

    func setMinimized(_ minimized: Bool) { set(kAXMinimizedAttribute, minimized ? kCFBooleanTrue : kCFBooleanFalse) }
    func makeMain() { set(kAXMainAttribute, kCFBooleanTrue) }
    func makeFrontmost() { set(kAXFrontmostAttribute, kCFBooleanTrue) }
    func raise() { AXUIElementPerformAction(self, kAXRaiseAction as CFString) }

    func close() {
        guard let button = element(kAXCloseButtonAttribute) else { return }
        AXUIElementPerformAction(button, kAXPressAction as CFString)
    }

    func setFrame(_ frame: CGRect) {
        var origin = frame.origin, size = frame.size
        guard let position = AXValueCreate(.cgPoint, &origin), let dimensions = AXValueCreate(.cgSize, &size) else { return }
        // Позиция дважды: система не даёт увеличить окно за край экрана.
        set(kAXPositionAttribute, position)
        set(kAXSizeAttribute, dimensions)
        set(kAXPositionAttribute, position)
    }
}
