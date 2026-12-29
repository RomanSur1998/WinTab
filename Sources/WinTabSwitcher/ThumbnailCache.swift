import AppKit
import WinTabSystem

/// Последние снимки окон: панель открывается сразу с картинками.
@MainActor
public final class ThumbnailCache {
    private(set) var images: [CGWindowID: CGImage] = [:]

    public init() {}

    /// Забыть закрытые окна.
    func keep(_ ids: Set<CGWindowID>) {
        images = images.filter { ids.contains($0.key) }
    }

    func refresh(_ windows: [WindowInfo], deliver: @escaping (CGWindowID, CGImage) -> Void) {
        // Свёрнутое окно не меняется, а новый снимок может выйти пустым.
        let stale = windows.filter { !$0.minimized || images[$0.id] == nil }
        Thumbnails.capture(Set(stale.map(\.id))) { [weak self] id, image in
            self?.images[id] = image
            deliver(id, image)
        }
    }
}
