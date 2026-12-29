import AppKit
import WinTabCore
import WinTabSupport
import WinTabSystem

/// Какие окна показывать и как объединять их в плитки.
@MainActor
struct TileBuilder {
    let store: WindowStore
    let snapper: Snapper

    /// `onlyApp` не nil в режиме ⌘+`: окна только этого приложения.
    func windows(onlyApp: pid_t?) -> [WindowInfo] {
        // ⌘+` внутри исключённого приложения всё равно показывает его окна.
        let excluded = onlyApp == nil ? Pref.excluded : []
        let skipped = Set(NSWorkspace.shared.runningApplications
            .filter { excluded.contains($0.bundleIdentifier ?? "") }.map(\.processIdentifier))
        return store.list().filter {
            !skipped.contains($0.pid) && (onlyApp == nil || $0.pid == onlyApp)
                && (Pref.bool(Pref.showMinimized) || !$0.minimized)
                && (Pref.bool(Pref.showHidden) || !$0.hidden)
                && (Pref.bool(Pref.showOtherSpaces) || $0.space == nil)
        }
    }

    /// Как в Windows 11: окна по порядку использования, а плитка группы — сразу после первого её окна.
    func tiles(for windows: [WindowInfo], grouped showGroups: Bool) -> [Tile] {
        var tiles = windows.map { Tile(windows: [$0], area: nil) }
        guard Pref.bool(Pref.snapGroups), showGroups else { return tiles }

        /// Плитка группы идёт сразу после первого её окна.
        func add(_ members: [WindowInfo], area: CGRect) {
            let ids = Set(members.map(\.id))
            guard let at = tiles.firstIndex(where: { !$0.isGroup && ids.contains($0.windows[0].id) }) else { return }
            tiles.insert(Tile(windows: members, area: area), at: at + 1)
        }

        // Сначала запомненные группы: они не распадаются, если их перекрыть.
        var grouped = Set<CGWindowID>()
        for group in snapper.groups(among: windows) {
            add(group.windows, area: group.area)
            grouped.formUnion(group.windows.map(\.id))
        }
        // Затем расставленные без нас — по тому, как окна лежат на экране сейчас.
        for display in Display.all {
            let area = display.area
            let visible = windows.filter {
                !$0.minimized && !$0.hidden && $0.space == nil && !grouped.contains($0.id)
                    && area.contains(CGPoint(x: $0.frame.midX, y: $0.frame.midY))
            }
            let order = zSorted(visible)
            for ids in SnapGroups.detect(order.map { SnapCandidate(id: $0.id, frame: $0.frame) }, area: area) {
                add(order.filter { ids.contains($0.id) }, area: area)
            }
        }
        return tiles
    }

    private func zSorted(_ windows: [WindowInfo]) -> [WindowInfo] {
        WindowServer.onScreenOrder().compactMap { id in windows.first { $0.id == id } }
    }
}
