import AppKit
import ServiceManagement
import SwiftUI
import WinTabSupport

struct GeneralTab: View {
    @AppStorage(Pref.commandTab) private var commandTab = Pref.Default.commandTab
    @AppStorage(Pref.optionTab) private var optionTab = Pref.Default.optionTab
    @AppStorage(Pref.appWindows) private var appWindows = Pref.Default.appWindows
    @AppStorage(Pref.desktopHotkey) private var desktopHotkey = Pref.Default.desktopHotkey
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var loginError: String?
    @State private var accessibility = AXIsProcessTrusted()
    @State private var screen = CGPreflightScreenCaptureAccess()
    private let refresh = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        Form {
            Section {
                Toggle("Запускать при входе в систему", isOn: Binding(get: { launchAtLogin }, set: { setLaunchAtLogin($0) }))
                if let loginError { Text(loginError).font(.caption).foregroundStyle(.red) }
            }
            Section("Сочетания клавиш") {
                Toggle("⌘+Tab — вместо системного переключателя", isOn: $commandTab)
                Toggle("⌥+Tab", isOn: $optionTab)
                Toggle("⌘+` — окна текущего приложения", isOn: $appWindows)
                Toggle("⌃⌥D — показать стол", isOn: $desktopHotkey)
            }
            Section("Разрешения") {
                permission("Универсальный доступ", granted: accessibility, pane: "Privacy_Accessibility")
                permission("Запись экрана (миниатюры)", granted: screen, pane: "Privacy_ScreenCapture")
            }
        }
        .onReceive(refresh) { _ in
            accessibility = AXIsProcessTrusted()
            screen = CGPreflightScreenCaptureAccess()
            launchAtLogin = SMAppService.mainApp.status == .enabled
        }
    }

    private func permission(_ title: String, granted: Bool, pane: String) -> some View {
        LabeledContent(title) {
            if granted {
                Label("выдано", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
            } else {
                Button("Открыть настройки") {
                    NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?\(pane)")!)
                }
            }
        }
    }

    private func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            loginError = nil
        } catch {
            loginError = "Не получилось: \(error.localizedDescription)"
        }
        launchAtLogin = SMAppService.mainApp.status == .enabled
    }
}
