import AppKit
import WinTabCore
import WinTabSupport
import WinTabSystem

@MainActor
public final class Switcher {
    let store: WindowStore
    let builder: TileBuilder
    let view = SwitcherView()
    private let panel: SwitcherPanel
    private var showWork: DispatchWorkItem?
    private(set) var isOpen = false
    public var onFinish: () -> Void = {}
    var windows: [WindowInfo] = []
    /// Не nil в режиме ⌘+`: показываем окна только этого приложения.
    var onlyApp: pid_t?
    /// Только что убранные с экрана окна: отпускание клавиши не должно тут же их возвращать.
    var justTucked = Set<CGWindowID>()
    let cache: ThumbnailCache
    /// Положение «указателя» пальцев на панели; nil — начать с выбранной плитки.
    private var pointer: CGPoint?

    public init(store: WindowStore, snapper: Snapper, cache: ThumbnailCache) {
        self.store = store
        self.cache = cache
        builder = TileBuilder(store: store, snapper: snapper)
        panel = SwitcherPanel(content: view)

        // Щелчок мимо панели отменяет переключение.
        NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            if self?.isOpen == true { self?.cancel() }
        }

        view.onHover = { [weak self] i in self?.select(i) }
        view.onClick = { [weak self] i in self?.justTucked = []; self?.view.selected = i; self?.commit() }
        view.onMinimize = { [weak self] i in self?.minimize(i) }
        view.onClose = { [weak self] i in self?.close(i) }
    }

    /// Команды, не относящиеся к панели, пропускаются.
    public func handle(_ command: Command) {
        switch command {
        case let .open(backward, currentAppOnly): open(backward: backward, currentAppOnly: currentAppOnly)
        case let .step(delta): step(delta)
        case let .stepRow(delta): stepRow(delta)
        case let .slide(dx, dy): slide(dx: dx, dy: dy)
        case let .drag(dx, dy): drag(dx: dx, dy: dy)
        case .commit: commit()
        case .cancel: cancel()
        case .closeSelected: close(view.selected)
        case .minimizeSelected: minimize(view.selected)
        case .hideSelected: hide(view.selected)
        case .quitSelected: quit(view.selected)
        case let .pick(index): pick(index)
        case .startSearch: startSearch()
        case let .type(text): type(text)
        case .deleteBackward: deleteBackward()
        case .snap, .snapZone, .toggleDesktop, .showDesktop, .restoreDesktop: break
        }
    }

    private func open(backward: Bool, currentAppOnly: Bool) {
        onlyApp = currentAppOnly ? NSWorkspace.shared.frontmostApplication?.processIdentifier : nil
        windows = builder.windows(onlyApp: onlyApp)
        justTucked = []
        panel.appearance = Pref.appearance
        view.preferredThumbHeight = Pref.number(Pref.thumbnailSize)
        view.query = nil
        view.showsHints = Pref.bool(Pref.showHints)
        let tiles = builder.tiles(for: windows, grouped: onlyApp == nil)
        isOpen = true
        writeLog("открытие\(currentAppOnly ? " (только текущее приложение, pid \(onlyApp ?? 0))" : ""): плиток \(tiles.count), скрытых \(windows.filter(\.hidden).count), "
            + "свёрнутых \(windows.filter(\.minimized).count), на других столах \(windows.filter { $0.space != nil }.count)")
        guard !tiles.isEmpty else { return }
        // Сразу показываем прошлые снимки, свежие подменят их по мере готовности.
        if onlyApp == nil { cache.keep(Set(windows.map(\.id))) }
        view.thumbnails = cache.images
        present(tiles)
        // Alt+Tab выбирает предыдущее окно, Alt+Shift+Tab — самое давнее.
        view.selected = backward ? tiles.count - 1 : min(1, tiles.count - 1)

        cache.refresh(tiles.flatMap(\.windows)) { [weak self] id, image in
            self?.view.thumbnails[id] = image
        }
        // Быстрое нажатие Alt+Tab переключает окно без показа панели, как в Windows.
        let work = DispatchWorkItem { [weak self] in self?.panel.appear() }
        showWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Pref.number(Pref.showDelay), execute: work)
    }

    private func present(_ tiles: [Tile]) {
        pointer = nil
        let mouse = NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(mouse) }) ?? NSScreen.main else { return }
        let size = view.layout(tiles: tiles, screen: screen.visibleFrame.size)
        panel.center(on: screen, size: size)
        view.frame = panel.contentView!.bounds
    }

    private func select(_ index: Int) {
        pointer = nil
        if index != view.selected { justTucked = [] }
        view.selected = index
    }

    private func step(_ delta: Int) {
        let count = view.tiles.count
        guard count > 0 else { return }
        select((view.selected + delta + count) % count)
        reveal()
    }

    private func stepRow(_ delta: Int) {
        guard !view.tiles.isEmpty else { return }
        select(view.neighbor(rowStep: delta))
        reveal()
    }

    /// Движение пальцами: без переходов по кругу и на другую строку.
    private func slide(dx: Int, dy: Int) {
        guard !view.tiles.isEmpty else { return }
        select(view.clampedNeighbor(dx: dx, dy: dy))
        reveal()
    }

    /// Выделение следует за пальцами; `dx`, `dy` — в точках панели, y вниз.
    private func drag(dx: CGFloat, dy: CGFloat) {
        let frames = view.tileFrames
        guard frames.indices.contains(view.selected) else { return }
        let from = pointer ?? CGPoint(x: frames[view.selected].midX, y: frames[view.selected].midY)
        let to = Pointer.clamp(CGPoint(x: from.x + dx, y: from.y + dy), to: frames)
        pointer = to
        let index = Pointer.pick(to, current: view.selected, frames: frames)
        if index != view.selected {
            justTucked = []
            view.selected = index
            if Pref.bool(Pref.haptics) {
                NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
            }
        }
        reveal()
    }

    func reveal() {
        showWork?.cancel()
        panel.appear()
    }

    private func startSearch() {
        guard view.query == nil else { return }
        view.query = ""
        refilter(selecting: view.selected)
        reveal()
    }

    private func type(_ text: String) {
        guard let query = view.query else { return }
        view.query = query + text
        refilter(selecting: 0)
    }

    private func deleteBackward() {
        guard let query = view.query, !query.isEmpty else { return }
        view.query = String(query.dropLast())
        refilter(selecting: 0)
    }

    /// Пересобирает плитки после поиска, закрытия или сворачивания.
    func refilter(selecting index: Int) {
        let tiles: [Tile]
        if let query = view.query, !query.isEmpty {
            tiles = windows.filter { Search.matches(query, title: $0.title, app: $0.app) }
                .map { Tile(windows: [$0], area: nil) } // при поиске группы не нужны
        } else {
            tiles = builder.tiles(for: windows, grouped: onlyApp == nil)
        }
        present(tiles)
        if !tiles.isEmpty { view.selected = min(max(index, 0), tiles.count - 1) }
    }

    func commit() {
        var target = view.tiles.indices.contains(view.selected) ? view.tiles[view.selected].windows : []
        if target.count == 1, justTucked.contains(target[0].id) { target = [] }
        cancel()
        store.focus(target)
    }

    func cancel() {
        showWork?.cancel()
        panel.orderOut(nil)
        _ = view.layout(tiles: [], screen: NSSize(width: 1000, height: 800))
        isOpen = false
        onFinish()
    }
}
