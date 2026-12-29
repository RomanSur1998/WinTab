import CoreGraphics

public enum SnapZone: String, CaseIterable, Codable {
    case left, right, topLeft, topRight, bottomLeft, bottomRight, maximized
    case leftThird, centerThird, rightThird, leftTwoThirds, rightTwoThirds
    case almostMaximized

    /// Зона в долях экрана, ось y направлена вниз.
    public var unit: CGRect {
        switch self {
        case .left: CGRect(x: 0, y: 0, width: 0.5, height: 1)
        case .right: CGRect(x: 0.5, y: 0, width: 0.5, height: 1)
        case .topLeft: CGRect(x: 0, y: 0, width: 0.5, height: 0.5)
        case .topRight: CGRect(x: 0.5, y: 0, width: 0.5, height: 0.5)
        case .bottomLeft: CGRect(x: 0, y: 0.5, width: 0.5, height: 0.5)
        case .bottomRight: CGRect(x: 0.5, y: 0.5, width: 0.5, height: 0.5)
        case .maximized: CGRect(x: 0, y: 0, width: 1, height: 1)
        case .leftThird: CGRect(x: 0, y: 0, width: 1.0 / 3, height: 1)
        case .centerThird: CGRect(x: 1.0 / 3, y: 0, width: 1.0 / 3, height: 1)
        case .rightThird: CGRect(x: 2.0 / 3, y: 0, width: 1.0 / 3, height: 1)
        case .leftTwoThirds: CGRect(x: 0, y: 0, width: 2.0 / 3, height: 1)
        case .rightTwoThirds: CGRect(x: 1.0 / 3, y: 0, width: 2.0 / 3, height: 1)
        case .almostMaximized: CGRect(x: 0.05, y: 0.05, width: 0.9, height: 0.9)
        }
    }

    public func frame(in area: CGRect) -> CGRect {
        CGRect(x: area.minX + unit.minX * area.width, y: area.minY + unit.minY * area.height,
               width: unit.width * area.width, height: unit.height * area.height).integral
    }

    public func overlaps(_ other: SnapZone) -> Bool {
        let common = unit.intersection(other.unit)
        return !common.isNull && common.width > 0.001 && common.height > 0.001
    }

    /// Зона, которая занимает остаток экрана, — для неё Snap Assist предлагает второе окно.
    public var complement: SnapZone? {
        switch self {
        case .left: .right
        case .right: .left
        case .leftThird: .rightTwoThirds
        case .rightTwoThirds: .leftThird
        case .rightThird: .leftTwoThirds
        case .leftTwoThirds: .rightThird
        case .topLeft, .topRight, .bottomLeft, .bottomRight, .maximized, .almostMaximized, .centerThird: nil
        }
    }
}

public enum SnapArrow { case left, right, up, down }

public enum SnapMove: Equatable {
    case snap(SnapZone)
    case otherScreen(SnapZone) // на соседний экран в сторону стрелки; если его нет — ничего
    case restore, minimize, none

    /// Поведение Win+стрелки. `zone == nil` — окно стоит свободно.
    public static func next(from zone: SnapZone?, arrow: SnapArrow) -> SnapMove {
        switch (arrow, zone) {
        case (.left, nil), (.left, .maximized): .snap(.left)
        case (.left, .left): .otherScreen(.right)
        case (.left, .right): .restore
        case (.left, .topRight): .snap(.topLeft)
        case (.left, .bottomRight): .snap(.bottomLeft)
        case (.left, .topLeft): .otherScreen(.topRight)
        case (.left, .bottomLeft): .otherScreen(.bottomRight)

        case (.right, nil), (.right, .maximized): .snap(.right)
        case (.right, .right): .otherScreen(.left)
        case (.right, .left): .restore
        case (.right, .topLeft): .snap(.topRight)
        case (.right, .bottomLeft): .snap(.bottomRight)
        case (.right, .topRight): .otherScreen(.topLeft)
        case (.right, .bottomRight): .otherScreen(.bottomLeft)

        case (.up, nil): .snap(.maximized)
        case (.up, .left): .snap(.topLeft)
        case (.up, .right): .snap(.topRight)
        case (.up, .bottomLeft): .snap(.left)
        case (.up, .bottomRight): .snap(.right)
        case (.up, .maximized), (.up, .topLeft), (.up, .topRight): .none

        case (.down, nil), (.down, .bottomLeft), (.down, .bottomRight): .minimize
        case (.down, .maximized): .restore
        case (.down, .left): .snap(.bottomLeft)
        case (.down, .right): .snap(.bottomRight)
        case (.down, .topLeft): .snap(.left)
        case (.down, .topRight): .snap(.right)

        // Трети: стрелки двигают окно по долям, с крайней — на соседний экран.
        case (.left, .leftThird): .otherScreen(.rightThird)
        case (.left, .centerThird): .snap(.leftThird)
        case (.left, .rightThird): .snap(.centerThird)
        case (.left, .leftTwoThirds): .otherScreen(.rightTwoThirds)
        case (.left, .rightTwoThirds): .snap(.leftTwoThirds)
        case (.right, .rightThird): .otherScreen(.leftThird)
        case (.right, .centerThird): .snap(.rightThird)
        case (.right, .leftThird): .snap(.centerThird)
        case (.right, .rightTwoThirds): .otherScreen(.leftTwoThirds)
        case (.right, .leftTwoThirds): .snap(.rightTwoThirds)
        case (.up, .leftThird), (.up, .centerThird), (.up, .rightThird),
             (.up, .leftTwoThirds), (.up, .rightTwoThirds): .snap(.maximized)
        case (.down, .leftThird), (.down, .centerThird), (.down, .rightThird),
             (.down, .leftTwoThirds), (.down, .rightTwoThirds): .restore

        case (.left, .almostMaximized): .snap(.left)
        case (.right, .almostMaximized): .snap(.right)
        case (.up, .almostMaximized): .snap(.maximized)
        case (.down, .almostMaximized): .restore
        }
    }
}

/// Помнит, какие окна расставлены вместе: по одной раскладке на экран.
/// Группа не распадается, когда её перекрывают другие окна.
public struct SnapMemory: Codable {
    private var screens: [UInt32: [UInt32: SnapZone]] = [:]

    public init() {}

    public mutating func place(_ window: UInt32, zone: SnapZone, screen: UInt32) {
        remove(window)
        // Новое окно вытесняет из раскладки те, чьё место заняло.
        var layout = (screens[screen] ?? [:]).filter { !$0.value.overlaps(zone) }
        layout[window] = zone
        screens[screen] = layout
    }

    public mutating func remove(_ window: UInt32) {
        for key in screens.keys { screens[key]?[window] = nil }
    }

    public var groups: [[UInt32: SnapZone]] {
        screens.keys.sorted().compactMap { screens[$0]!.count >= 2 ? screens[$0] : nil }
    }
}
