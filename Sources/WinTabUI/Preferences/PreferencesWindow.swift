import AppKit
import SwiftUI

@MainActor
public final class PreferencesWindow {
    private var window: NSWindow?

    public init() {}

    public func show() {
        if window == nil {
            let new = NSWindow(contentViewController: NSHostingController(rootView: PreferencesView()))
            new.title = "Настройки WinTab"
            new.styleMask = [.titled, .closable]
            new.isReleasedWhenClosed = false
            new.center()
            window = new
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}
