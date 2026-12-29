import Foundation
import WinTabSupport
import WinTabSystem

/// `--list`: сколько окон видит WinTab и как быстро он их собирает.
/// Первый проход холодный (ищет окна на других столах), следующие — обычные.
@MainActor
func logWindowList(_ store: WindowStore) {
    var all: [WindowInfo] = []
    let times = (1...5).map { _ in
        let started = Date()
        all = store.list()
        return Int(Date().timeIntervalSince(started) * 1000)
    }
    writeLog("сбор списка окон, мс: \(times)")
    writeLog("окон \(all.count), скрытых \(all.filter(\.hidden).count), свёрнутых \(all.filter(\.minimized).count), "
        + "на других столах \(all.filter { $0.space != nil }.count)")
}
