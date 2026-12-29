import AppKit
import SwiftUI
import WinTabSupport

/// Приложения, окна которых не показываются в переключателе.
struct ExcludedApps: View {
    @State private var excluded = Pref.excluded

    var body: some View {
        Section("Не показывать в переключателе") {
            ForEach(excluded.sorted(), id: \.self) { id in
                LabeledContent(name(of: id)) {
                    Button("Вернуть") { update { $0.remove(id) } }
                }
            }
            Menu("Добавить приложение…") {
                ForEach(candidates, id: \.id) { app in
                    Button(app.name) { update { $0.insert(app.id) } }
                }
            }
        }
    }

    /// Запущенные приложения с окнами, ещё не исключённые.
    private var candidates: [(id: String, name: String)] {
        NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .compactMap { app in app.bundleIdentifier.map { (id: $0, name: app.localizedName ?? $0) } }
            .filter { !excluded.contains($0.id) }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    private func name(of id: String) -> String {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) else { return id }
        return FileManager.default.displayName(atPath: url.path)
    }

    private func update(_ change: (inout Set<String>) -> Void) {
        change(&excluded)
        UserDefaults.standard.set(excluded.sorted(), forKey: Pref.excludedApps)
    }
}
