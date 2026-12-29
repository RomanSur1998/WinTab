import AppKit

/// Публичный список окон Core Graphics: что есть в системе и в каком порядке по глубине.
public enum WindowServer {
    /// Номера видимых окон сверху вниз.
    public static func onScreenOrder() -> [CGWindowID] {
        info([.optionOnScreenOnly, .excludeDesktopElements]).compactMap { $0[kCGWindowNumber as String] as? CGWindowID }
    }

    /// Рамки обычных окон чужих приложений на экране; мелкие служебные не считаются.
    static func appWindowFrames() -> [CGRect] {
        info([.optionOnScreenOnly, .excludeDesktopElements]).compactMap { window in
            guard window[kCGWindowLayer as String] as? Int == 0,
                  window[kCGWindowOwnerPID as String] as? pid_t != getpid(),
                  let bounds = window[kCGWindowBounds as String] as? NSDictionary,
                  let frame = CGRect(dictionaryRepresentation: bounds),
                  frame.width > 50, frame.height > 50 else { return nil }
            return frame
        }
    }

    static func info(_ options: CGWindowListOption) -> [[String: Any]] {
        CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] ?? []
    }
}
