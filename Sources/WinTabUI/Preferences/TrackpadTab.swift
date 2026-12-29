import SwiftUI
import WinTabSupport

struct TrackpadTab: View {
    @AppStorage(Pref.swipeSwitch) private var swipeSwitch = Pref.Default.swipeSwitch
    @AppStorage(Pref.swipeDesktop) private var swipeDesktop = Pref.Default.swipeDesktop
    @AppStorage(Pref.haptics) private var haptics = Pref.Default.haptics

    var body: some View {
        Form {
            Section("Жесты тремя пальцами") {
                Toggle("Влево или вправо — переключать окна", isOn: $swipeSwitch)
                Toggle("Вниз — показать стол, вверх — вернуть окна", isOn: $swipeDesktop)
            }
            Section("Скорость перемещения") {
                SpeedSlider()
                Toggle("Тактильный отклик при переходе", isOn: $haptics)
            }
        }
    }
}
