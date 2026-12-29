import SwiftUI
import WinTabSupport

struct WindowsTab: View {
    @AppStorage(Pref.snapKey) private var snapKey = Pref.Default.snapKey
    @AppStorage(Pref.showMinimized) private var minimized = Pref.Default.showMinimized
    @AppStorage(Pref.showHidden) private var hidden = Pref.Default.showHidden
    @AppStorage(Pref.showOtherSpaces) private var otherSpaces = Pref.Default.showOtherSpaces
    @AppStorage(Pref.snapGroups) private var groups = Pref.Default.snapGroups
    @AppStorage(Pref.snapAssist) private var assist = Pref.Default.snapAssist
    @AppStorage(Pref.dragSnap) private var dragSnap = Pref.Default.dragSnap
    @AppStorage(Pref.commandB) private var commandB = Pref.Default.commandB
    @AppStorage(Pref.commandUp) private var commandUp = Pref.Default.commandUp

    var body: some View {
        Form {
            Section("Расстановка окон (Win+стрелки)") {
                Picker("Клавиша Win", selection: $snapKey) {
                    Text("⌃⌘ + стрелки").tag(SnapKey.controlCommand)
                    Text("⌃⌥ + стрелки (вместо Rectangle)").tag(SnapKey.controlOption)
                    Text("⌘ + стрелки").tag(SnapKey.command)
                    Text("Выключено").tag(SnapKey.off)
                }
                if snapKey == .command {
                    Text("⌘+стрелки перестанут перемещать курсор в тексте.").font(.caption).foregroundStyle(.orange)
                }
                if snapKey.isCompound {
                    Text("Win+1, 2, 3 — трети экрана; Win+4, 5 — две трети.").font(.caption).foregroundStyle(.secondary)
                }
                Toggle("⌘B — почти на весь экран (вместо «жирного шрифта» в редакторах)", isOn: $commandB)
                Toggle("⌘↑ — развернуть (вместо перехода в начало документа)", isOn: $commandUp)
                Toggle("Предлагать второе окно на свободное место", isOn: $assist)
                Toggle("Расставлять перетаскиванием к краю", isOn: $dragSnap)
                if dragSnap {
                    Text("Выключите такую же функцию macOS: Настройки → Рабочий стол и Dock → «Окна», иначе они будут мешать друг другу.")
                        .font(.caption).foregroundStyle(.orange)
                }
            }
            Section("Показывать в переключателе") {
                Toggle("Свёрнутые окна", isOn: $minimized)
                Toggle("Окна скрытых приложений", isOn: $hidden)
                Toggle("Окна с других рабочих столов", isOn: $otherSpaces)
                Toggle("Snap-группы отдельной плиткой", isOn: $groups)
            }
            ExcludedApps()
        }
    }
}
