import CoreGraphics

/// Показан ли стол. Система не сообщает это напрямую, но видно по окнам:
/// в этом режиме они уехали за края, и от каждого торчит только узкая полоска.
public enum DesktopState {
    private static let sliver: CGFloat = 20

    public static func isShown(windows: [CGRect], screens: [CGRect]) -> Bool {
        !windows.isEmpty && windows.allSatisfy { window in
            screens.allSatisfy { screen in
                let visible = window.intersection(screen)
                return visible.isNull || min(visible.width, visible.height) <= sliver
            }
        }
    }
}
