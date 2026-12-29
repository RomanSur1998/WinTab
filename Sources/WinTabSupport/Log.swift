import Foundation

public func writeLog(_ state: String) {
    NSLog("WinTab: %@", state)
    let url = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Logs/WinTab.log")
    let line = Data("\(Date()) pid=\(getpid()) \(state)\n".utf8)
    rotate(url)
    if let file = try? FileHandle(forWritingTo: url) {
        _ = try? file.seekToEnd()
        try? file.write(contentsOf: line)
    } else {
        try? line.write(to: url)
    }
}

/// Лог не растёт бесконечно: после мегабайта остаётся одна предыдущая копия.
private func rotate(_ url: URL) {
    let size = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int) ?? 0
    guard size > 1_000_000 else { return }
    let old = url.deletingPathExtension().appendingPathExtension("old.log")
    try? FileManager.default.removeItem(at: old)
    try? FileManager.default.moveItem(at: url, to: old)
}
