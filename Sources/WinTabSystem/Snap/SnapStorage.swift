import CoreGraphics
import Foundation
import WinTabCore

/// Что Snapper помнит о расстановке и как это переживает перезапуск WinTab.
struct SnapState {
    struct Placement: Codable {
        let zone: SnapZone
        let screen: UInt32
        let frame: CGRect // какой размер окно приняло на самом деле
    }

    var placements: [CGWindowID: Placement] = [:]
    var original: [CGWindowID: CGRect] = [:] // размер до расстановки
    var memory = SnapMemory()
}

/// Номера окон имеют смысл только до перезагрузки, поэтому вместе с ними пишется время загрузки.
enum SnapStorage {
    private struct Saved: Codable {
        let boot: Int
        let placements: [CGWindowID: SnapState.Placement]
        let original: [CGWindowID: CGRect]
        let memory: SnapMemory
    }

    private static let key = "snapState"

    private static var bootTime: Int {
        var time = timeval()
        var size = MemoryLayout<timeval>.stride
        sysctlbyname("kern.boottime", &time, &size, nil, 0)
        return time.tv_sec
    }

    static func save(_ state: SnapState) {
        let saved = Saved(boot: bootTime, placements: state.placements, original: state.original, memory: state.memory)
        UserDefaults.standard.set(try? JSONEncoder().encode(saved), forKey: key)
    }

    static func load() -> SnapState {
        guard let data = UserDefaults.standard.data(forKey: key),
              let saved = try? JSONDecoder().decode(Saved.self, from: data),
              saved.boot == bootTime else { return SnapState() }
        return SnapState(placements: saved.placements, original: saved.original, memory: saved.memory)
    }
}
