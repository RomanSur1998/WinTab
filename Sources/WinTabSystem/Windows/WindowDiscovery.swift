import AppKit

/// Находит окна приложения, включая те, что лежат на других рабочих столах и не видны через обычный AX-список.
struct WindowDiscovery {
    /// Найденные элементы окон с других столов и окна, для которых поиск ничего не дал.
    private var remote: [CGWindowID: AXUIElement] = [:]
    private var unresolved = Set<CGWindowID>()

    /// Обычные окна всех приложений на всех столах по данным оконного сервера.
    /// Заодно забывает про окна, которых больше нет.
    mutating func systemWindows() -> [pid_t: Set<CGWindowID>] {
        var result: [pid_t: Set<CGWindowID>] = [:]
        var alive = Set<CGWindowID>()
        for info in WindowServer.info([.optionAll, .excludeDesktopElements]) {
            guard let id = info[kCGWindowNumber as String] as? CGWindowID else { continue }
            alive.insert(id)
            guard info[kCGWindowLayer as String] as? Int == 0,
                  let pid = info[kCGWindowOwnerPID as String] as? pid_t,
                  let bounds = info[kCGWindowBounds as String] as? [String: CGFloat],
                  bounds["Width"] ?? 0 > 100, bounds["Height"] ?? 0 > 100 else { continue }
            result[pid, default: []].insert(id)
        }
        remote = remote.filter { alive.contains($0.key) }
        unresolved.formIntersection(alive)
        return result
    }

    /// AX-элементы окон приложения. `known` — что о нём знает оконный сервер.
    mutating func elements(pid: pid_t, known: Set<CGWindowID>) -> [CGWindowID: AXUIElement] {
        var elements: [CGWindowID: AXUIElement] = [:]
        for window in AXUIElement.application(pid, timeout: 0.2).windows {
            if let id = window.windowID { elements[id] = window }
        }
        let others = known.subtracting(elements.keys)
        let unknown = others.filter { remote[$0] == nil && !unresolved.contains($0) && !Spaces.of($0).isEmpty }
        if !unknown.isEmpty {
            let found = Spaces.elements(pid: pid, wanted: unknown)
            remote.merge(found) { _, new in new }
            unresolved.formUnion(unknown.subtracting(found.keys))
        }
        for id in others { elements[id] = remote[id] }
        return elements
    }
}
