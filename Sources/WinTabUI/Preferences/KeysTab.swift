import SwiftUI
import WinTabSupport

/// Шпаргалка по всем клавишам и жестам.
struct KeysTab: View {
    @AppStorage(Pref.snapKey) private var snapKey = Pref.Default.snapKey

    @AppStorage(Pref.commandB) private var commandB = Pref.Default.commandB
    @AppStorage(Pref.commandUp) private var commandUp = Pref.Default.commandUp

    var body: some View {
        Form {
            section("Открыть переключатель", [
                ("⌘⇥ или ⌥⇥", "следующее окно"), ("⇧ вместе с ними", "в обратную сторону"),
                ("⌘`", "окна текущего приложения"), ("⌃⌘⇥", "панель остаётся открытой"),
            ])
            section("Пока панель открыта", [
                ("⇥, стрелки", "выбор"), ("↩, пробел", "открыть"), ("1–9", "открыть по номеру"),
                ("⌫, F4", "закрыть окно"), ("M", "свернуть или развернуть"), ("H", "скрыть приложение"),
                ("Q", "завершить приложение"), ("S или /", "поиск"), ("Esc", "отмена"),
            ])
            if let win = snapKey.symbols {
                section("Расстановка окон", [
                    ("\(win) ← →", "половина экрана"), ("\(win) ↑", "развернуть или верхняя четверть"),
                    ("\(win) ↓", "вернуть, свернуть или нижняя четверть"),
                ] + (snapKey.isCompound ? [("\(win) 1 2 3", "трети"), ("\(win) 4 5", "две трети")] : []))
            }
            if commandB || commandUp {
                section("Отдельные клавиши", (commandB ? [("⌘B", "почти на весь экран")] : [])
                    + (commandUp ? [("⌘↑", "развернуть")] : []))
            }
            section("Рабочий стол и трекпад", [
                ("⌃⌥D", "показать стол и вернуть окна"), ("Три пальца ← →", "переключение окон"),
                ("Три пальца ↓ ↑", "показать стол и вернуть"), ("Средняя кнопка", "закрыть окно в панели"),
            ])
        }
    }

    private func section(_ title: String, _ rows: [(String, String)]) -> some View {
        Section(title) {
            ForEach(rows, id: \.0) { keys, action in
                LabeledContent(action) { Text(keys).monospaced() }
            }
        }
    }
}
