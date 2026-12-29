import AppKit
import SwiftUI
import WinTabCore
import WinTabSupport

struct MenuView: View {
    let actions: MenuActions
    var trusted = AXIsProcessTrusted()
    @AppStorage(Pref.commandTab) private var commandTab = Pref.Default.commandTab
    @AppStorage(Pref.swipeSwitch) private var swipeSwitch = Pref.Default.swipeSwitch
    @AppStorage(Pref.swipeDesktop) private var swipeDesktop = Pref.Default.swipeDesktop
    @AppStorage(Pref.snapKey) private var snapKey = Pref.Default.snapKey

    private let zones: [(SnapZone, String)] = [
        (.left, "Левая половина"), (.right, "Правая половина"), (.maximized, "Развернуть"),
        (.almostMaximized, "Почти на весь экран"),
        (.topLeft, "Сверху слева"), (.topRight, "Сверху справа"),
        (.bottomLeft, "Снизу слева"), (.bottomRight, "Снизу справа"),
        (.leftThird, "Левая треть"), (.centerThird, "Средняя треть"), (.rightThird, "Правая треть"),
        (.leftTwoThirds, "Левые две трети"), (.rightTwoThirds, "Правые две трети"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 28, height: 28)
                Text("WinTab").font(.headline)
                Spacer()
                Circle().fill(trusted ? .green : .orange).frame(width: 7, height: 7)
                Text(trusted ? "работает" : "нет доступа").font(.caption).foregroundStyle(.secondary)
            }
            Divider()
            Text("Расставить активное окно").font(.caption).foregroundStyle(.secondary)
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(50), spacing: 14), count: 4), spacing: 10) {
                ForEach(zones, id: \.1) { zone, title in
                    ZoneButton(zone: zone, title: title) { actions.snap(zone) }
                }
            }
            .frame(maxWidth: .infinity)
            if let win = snapKey.symbols {
                Text(snapKey.isCompound ? "\(win) + стрелки · \(win) + 1–5 — трети" : "\(win) + стрелки")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Divider()
            VStack(spacing: 1) {
                Row(icon: "square.grid.2x2", title: "Все окна", shortcut: "⌘⇥", action: actions.showAll)
                Row(icon: "menubar.dock.rectangle", title: "Показать стол", shortcut: "⌃⌥D", action: actions.toggleDesktop)
            }
            Divider()
            Group {
                toggle("Заменять ⌘+Tab", $commandTab)
                toggle("Свайп для переключения", $swipeSwitch)
                toggle("Свайп вниз и вверх", $swipeDesktop)
            }
            SpeedSlider()
            Divider()
            VStack(spacing: 1) {
                Row(icon: "gearshape", title: "Настройки…", action: actions.settings)
                Row(icon: "power", title: "Выйти из WinTab") { NSApp.terminate(nil) }
            }
        }
        .padding(14)
        .frame(width: 280)
    }

    private func toggle(_ title: String, _ value: Binding<Bool>) -> some View {
        HStack {
            Text(title)
            Spacer()
            Toggle(title, isOn: value).toggleStyle(.switch).controlSize(.mini).labelsHidden()
        }
    }
}
