import AppKit

enum Spaces {
    /// Номера рабочих столов (с 1) по их системным идентификаторам.
    static func numbers() -> [Int: Int] {
        let displays = CGSCopyManagedDisplaySpaces(CGSMainConnectionID())?.takeRetainedValue() as? [[String: Any]] ?? []
        var result: [Int: Int] = [:]
        var number = 1
        for display in displays {
            for space in display["Spaces"] as? [[String: Any]] ?? [] {
                if let id = space["id64"] as? Int { result[id] = number; number += 1 }
            }
        }
        return result
    }

    /// Столы, на которых лежит окно. Пусто у служебных невидимых окон.
    static func of(_ window: CGWindowID) -> [Int] {
        CGSCopySpacesForWindows(CGSMainConnectionID(), 0x7, [window] as CFArray)?.takeRetainedValue() as? [Int] ?? []
    }

    /// AX-элементы окон приложения, включая другие столы: перебор внутренних номеров элементов.
    static func elements(pid: pid_t, wanted: Set<CGWindowID>) -> [CGWindowID: AXUIElement] {
        var found: [CGWindowID: AXUIElement] = [:]
        var token = Data(count: 20)
        token.replaceSubrange(0..<4, with: withUnsafeBytes(of: pid) { Data($0) })
        token.replaceSubrange(8..<12, with: withUnsafeBytes(of: Int32(0x636f636f)) { Data($0) })
        let deadline = Date().addingTimeInterval(0.15)
        for number: UInt64 in 0..<1000 where found.count < wanted.count && Date() < deadline {
            token.replaceSubrange(12..<20, with: withUnsafeBytes(of: number) { Data($0) })
            guard let element = _AXUIElementCreateWithRemoteToken(token as CFData)?.takeRetainedValue() else { continue }
            guard let id = element.windowID, wanted.contains(id), found[id] == nil,
                  element.isUserWindow else { continue }
            found[id] = element
        }
        return found
    }

    /// Выводит конкретное окно вперёд и при необходимости переключает рабочий стол.
    static func bringToFront(pid: pid_t, window: CGWindowID) {
        var psn = ProcessSerialNumber()
        guard GetProcessForPID(pid, &psn) == noErr else { return }
        _ = _SLPSSetFrontProcessWithOptions(&psn, window, 0x200)
        // Делает окно ключевым (формат записи события взят из AltTab / Hammerspoon).
        var bytes = [UInt8](repeating: 0, count: 0xf8)
        bytes[0x04] = 0xf8
        bytes[0x3a] = 0x10
        withUnsafeBytes(of: window) { id in for (i, byte) in id.enumerated() { bytes[0x3c + i] = byte } }
        for i in 0x20..<0x30 { bytes[i] = 0xff }
        for phase: UInt8 in [0x01, 0x02] {
            bytes[0x08] = phase
            _ = SLPSPostEventRecordTo(&psn, &bytes)
        }
    }
}
