import SwiftUI
import WinTabSupport

struct LookTab: View {
    @AppStorage(Pref.thumbnailSize) private var size = Pref.Default.thumbnailSize
    @AppStorage(Pref.theme) private var theme = Pref.Default.theme
    @AppStorage(Pref.showDelay) private var delay = Pref.Default.showDelay
    @AppStorage(Pref.showHints) private var hints = Pref.Default.showHints

    var body: some View {
        Form {
            Picker("Размер миниатюр", selection: $size) {
                Text("Маленькие").tag(120.0)
                Text("Средние").tag(160.0)
                Text("Крупные").tag(220.0)
            }.pickerStyle(.segmented)
            Picker("Тема", selection: $theme) {
                Text("Как в системе").tag("system")
                Text("Светлая").tag("light")
                Text("Тёмная").tag("dark")
            }.pickerStyle(.segmented)
            Picker("Появление панели", selection: $delay) {
                Text("Сразу").tag(0.0)
                Text("Как в Windows").tag(0.12)
                Text("С задержкой").tag(0.3)
            }.pickerStyle(.segmented)
            Toggle("Подсказки по клавишам внизу панели", isOn: $hints)
        }
    }
}
