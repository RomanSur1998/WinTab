import CoreGraphics

/// Расстановка перетаскиванием: какой зоне соответствует указатель у края экрана.
public enum DragEdge {
    /// `screen` — весь экран, ось y вниз. `corner` — высота угла, из которого ставится четверть.
    public static func zone(at point: CGPoint, screen: CGRect, margin: CGFloat = 6, corner: CGFloat = 120) -> SnapZone? {
        guard screen.insetBy(dx: -1, dy: -1).contains(point) else { return nil }
        let left = point.x <= screen.minX + margin, right = point.x >= screen.maxX - 1 - margin
        if left || right {
            if point.y <= screen.minY + corner { return left ? .topLeft : .topRight }
            if point.y >= screen.maxY - corner { return left ? .bottomLeft : .bottomRight }
            return left ? .left : .right
        }
        return point.y <= screen.minY + margin ? .maximized : nil
    }
}
