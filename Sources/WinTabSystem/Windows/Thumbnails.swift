import AppKit
@preconcurrency import ScreenCaptureKit

public enum Thumbnails {
    public static func capture(_ ids: Set<CGWindowID>, deliver: @escaping @MainActor (CGWindowID, CGImage) -> Void) {
        guard CGPreflightScreenCaptureAccess() else { return }
        Task {
            guard let content = try? await SCShareableContent.excludingDesktopWindows(true, onScreenWindowsOnly: false)
            else { return }
            for window in content.windows where ids.contains(window.windowID) {
                Task {
                    let config = SCStreamConfiguration()
                    let scale = min(1, 600 / max(window.frame.width, 1))
                    config.width = max(1, Int(window.frame.width * scale))
                    config.height = max(1, Int(window.frame.height * scale))
                    config.showsCursor = false
                    let filter = SCContentFilter(desktopIndependentWindow: window)
                    if let image = try? await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config) {
                        await deliver(window.windowID, image)
                    }
                }
            }
        }
    }
}
