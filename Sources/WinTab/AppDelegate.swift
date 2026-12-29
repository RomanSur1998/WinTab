import AppKit
@preconcurrency import ApplicationServices // системная константа объявлена как var
import WinTabCore
import WinTabInput
import WinTabSupport
import WinTabSwitcher
import WinTabSystem
import WinTabUI

/// Создаёт объекты, соединяет их колбэками и ждёт разрешений. Своей логики здесь нет.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let store = WindowStore()
    private let snapper = Snapper()
    private let thumbnails = ThumbnailCache()
    private let input = InputController()
    private let preferences = PreferencesWindow()
    private let menuPanel = MenuPanel()
    private lazy var switcher = Switcher(store: store, snapper: snapper, cache: thumbnails)
    private lazy var assist = SnapAssist(store: store, snapper: snapper, cache: thumbnails)
    private lazy var dragSnap = DragSnap(snapper: snapper)
    private var status: NSStatusItem!
    private var lastState = ""

    func applicationDidFinishLaunching(_ notification: Notification) {
        Pref.register()
        setUpStatusItem()
        connect()
        if CommandLine.arguments.contains("--settings") { preferences.show() }
        requestPermissions()
        waitForAccessibility()
    }

    /// Повторный запуск из «Программ» открывает настройки.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        preferences.show()
        return false
    }

    // MARK: - Сборка

    private func setUpStatusItem() {
        status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        status.button?.image = menuBarIcon()
        status.button?.imagePosition = .imageLeading
        status.button?.target = menuPanel
        status.button?.action = #selector(MenuPanel.toggle(_:))
    }

    private func connect() {
        input.onCommand = { [weak self] in self?.perform($0) }
        switcher.onFinish = { [weak self] in self?.input.switcherDidClose() }
        snapper.onSnapped = { [weak self] window, zone, display in
            self?.assist.offer(after: window, zone: zone, on: display)
        }
        menuPanel.actions = MenuActions(
            showAll: { [weak self] in self?.input.openSticky() },
            toggleDesktop: { [weak self] in self?.store.toggleDesktop() },
            snap: { [weak self] zone in self?.snapper.snap(to: zone) },
            settings: { [weak self] in self?.preferences.show() })
    }

    /// Связывает ввод с исполнителями.
    private func perform(_ command: Command) {
        assist.close()
        switch command {
        case .snap(let arrow): snapper.perform(arrow)
        case .snapZone(let zone): snapper.snap(to: zone)
        case .toggleDesktop: store.toggleDesktop()
        case .showDesktop: store.showDesktop()
        case .restoreDesktop: store.restoreDesktop()
        default: switcher.handle(command)
        }
    }

    // MARK: - Разрешения и запуск

    private func requestPermissions() {
        // Нужно только для миниатюр; без него показываются иконки приложений.
        if !CGPreflightScreenCaptureAccess() { CGRequestScreenCaptureAccess() }
        let prompt = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        AXIsProcessTrustedWithOptions(prompt)
    }

    /// Пользователь может выдать доступ в любой момент, поэтому проверяем раз в секунду.
    private func waitForAccessibility() {
        let trusted = AXIsProcessTrusted()
        if trusted, input.start() {
            start()
        } else {
            log(trusted ? "доступ есть, но перехватчик не создался" : "нет универсального доступа")
            status.button?.title = "!" // переключатель пока не работает
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in self?.waitForAccessibility() }
        }
    }

    private func start() {
        log("перехватчик создан, запись экрана=\(CGPreflightScreenCaptureAccess())")
        status.button?.title = ""
        store.startTracking()
        dragSnap.start()
        if CommandLine.arguments.contains("--list") {
            logWindowList(store)
        } else {
            // Первый сбор списка заметно дольше следующих — делаем его заранее, а не при первом ⌘+Tab.
            DispatchQueue.main.async { [weak self] in _ = self?.store.list() }
        }
    }

    private func log(_ state: String) {
        guard state != lastState else { return }
        lastState = state
        writeLog(state)
    }
}
