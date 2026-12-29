import AppKit
import WinTabCore
import WinTabSupport

/// «Показать стол»: системный, тот же, что в Mission Control. Все окна уезжают и возвращаются
/// одной анимацией, их места и порядок сохраняет сама система.
extension WindowStore {
    public func showDesktop() {
        if !isDesktopShown() { sendShowDesktop(true) }
    }

    public func restoreDesktop() {
        if isDesktopShown() { sendShowDesktop(false) }
    }

    public func toggleDesktop() {
        sendShowDesktop(!isDesktopShown())
    }

    private func isDesktopShown() -> Bool {
        // Пока идёт анимация, окна на полпути и по ним не понять: верим тому, что сами отправили.
        if let sent = lastDesktopCommand, Date().timeIntervalSince(sent.time) < 0.6 { return sent.shown }
        var count: UInt32 = 0
        var displays = [CGDirectDisplayID](repeating: 0, count: 16)
        CGGetActiveDisplayList(16, &displays, &count)
        return DesktopState.isShown(windows: WindowServer.appWindowFrames(),
                                    screens: displays.prefix(Int(count)).map(CGDisplayBounds))
    }

    private func sendShowDesktop(_ shown: Bool) {
        CoreDockSendNotification("com.apple.showdesktop.awake" as CFString, 0) // переключатель
        lastDesktopCommand = (shown, Date())
        writeLog(shown ? "показать стол" : "вернуть окна")
    }
}
