import AppKit
import SwiftUI

/// Выпадающая панель у значка в строке меню. Приложение не активируется,
/// поэтому раскладки применяются к окну, с которым вы работали.
@MainActor
public final class MenuPanel: NSObject, NSPopoverDelegate {
    private let popover = NSPopover()
    private var monitor: Any?
    private var pending: (() -> Void)? // действие, ждущее закрытия панели
    public var actions = MenuActions()

    public override init() {}

    @objc public func toggle(_ button: NSStatusBarButton) {
        if popover.isShown { return popover.performClose(nil) }
        // Действие выполняется после того, как панель закрылась.
        func closing(_ action: @escaping () -> Void) -> () -> Void {
            { [weak self] in
                self?.pending = action
                self?.popover.performClose(nil)
            }
        }
        let original = actions
        let wrapped = MenuActions(
            showAll: closing(original.showAll), toggleDesktop: closing(original.toggleDesktop),
            snap: { zone in closing { original.snap(zone) }() }, settings: closing(original.settings))
        let host = NSHostingController(rootView: MenuView(actions: wrapped))
        host.sizingOptions = .preferredContentSize
        popover.contentViewController = host
        popover.behavior = .transient
        popover.delegate = self
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        monitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            self?.popover.performClose(nil)
        }
    }

    public func popoverDidClose(_ notification: Notification) {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        pending?()
        pending = nil
    }
}
