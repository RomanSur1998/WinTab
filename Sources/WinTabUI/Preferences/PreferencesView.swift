import SwiftUI

struct PreferencesView: View {
    var body: some View {
        TabView {
            GeneralTab().tabItem { Label("Основные", systemImage: "gearshape") }
            WindowsTab().tabItem { Label("Окна", systemImage: "macwindow.on.rectangle") }
            LookTab().tabItem { Label("Вид", systemImage: "paintbrush") }
            TrackpadTab().tabItem { Label("Трекпад", systemImage: "hand.draw") }
            KeysTab().tabItem { Label("Клавиши", systemImage: "keyboard") }
        }
        .formStyle(.grouped)
        .frame(width: 520, height: 440)
        .padding(.top, 8)
    }
}
