import AppKit
import WinTabCore
import WinTabSupport
import WinTabSystem

/// Как в Windows 11: окно встало в часть экрана — на свободном месте предлагаем второе.
/// Выбор мышью; любой щелчок мимо или нажатие клавиши закрывает.
@MainActor
public final class SnapAssist {
    private let store: WindowStore
    private let snapper: Snapper
    private let cache: ThumbnailCache
    private let view = SwitcherView()
    private let panel: SwitcherPanel
    private var pending: DispatchWorkItem?

    public init(store: WindowStore, snapper: Snapper, cache: ThumbnailCache) {
        self.store = store
        self.snapper = snapper
        self.cache = cache
        panel = SwitcherPanel(content: view)
        view.showsControls = false
        view.onHover = { [weak self] in self?.view.selected = $0 }
        NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .keyDown]) { [weak self] _ in
            if self?.panel.isVisible == true { self?.close() }
        }
    }

    public func offer(after window: CGWindowID, zone: SnapZone, on display: Display) {
        close()
        guard Pref.bool(Pref.snapAssist), let free = zone.complement else { return }
        // Короткая пауза намеренно: пусть расставленное окно встанет на место до появления списка.
        let work = DispatchWorkItem { [weak self] in self?.show(free, on: display, except: window) }
        pending = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2, execute: work)
    }

    public func close() {
        pending?.cancel()
        panel.orderOut(nil)
    }

    private func show(_ zone: SnapZone, on display: Display, except: CGWindowID) {
        let area = zone.frame(in: display.area)
        let builder = TileBuilder(store: store, snapper: snapper)
        let all = builder.windows(onlyApp: nil).filter { !$0.minimized && !$0.hidden && $0.space == nil }
        // Если свободная часть уже занята, предлагать нечего.
        guard !all.contains(where: { $0.id != except && abs($0.frame.minX - area.minX) < 20
            && abs($0.frame.width - area.width) < 20 && abs($0.frame.height - area.height) < 20 }) else { return }
        let windows = all.filter { $0.id != except }
        guard !windows.isEmpty else { return }

        panel.appearance = Pref.appearance
        view.preferredThumbHeight = Pref.number(Pref.thumbnailSize)
        view.thumbnails = cache.images
        let size = view.layout(tiles: windows.map { Tile(windows: [$0], area: nil) }, screen: area.size)
        view.onClick = { [weak self] i in
            guard let self, windows.indices.contains(i) else { return }
            close()
            snapper.place(windows[i], in: zone, on: display)
            store.focus([windows[i]])
        }
        panel.center(in: flipped(area), size: size)
        view.frame = panel.contentView!.bounds
        panel.appear()
        cache.refresh(windows) { [weak self] id, image in self?.view.thumbnails[id] = image }
    }
}
