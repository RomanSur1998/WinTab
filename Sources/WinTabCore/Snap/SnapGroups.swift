import CoreGraphics

/// Окно для поиска Snap-групп. Координаты — любые, лишь бы общие с `area`.
public struct SnapCandidate {
    public let id: UInt32
    public let frame: CGRect
    public init(id: UInt32, frame: CGRect) {
        self.id = id
        self.frame = frame
    }
}

public enum SnapGroups {
    /// `windows` — окна одного экрана сверху вниз (z-order).
    /// Группа: 2+ окна без перекрытий, которые вместе закрывают почти весь экран
    /// и не заслонены посторонними окнами.
    public static func detect(_ windows: [SnapCandidate], area: CGRect,
                              minCoverage: CGFloat = 0.9, slack: CGFloat = 16) -> [[UInt32]] {
        var groups: [[UInt32]] = []
        var used = Set<UInt32>()
        let total = area.width * area.height
        guard total > 0 else { return [] }

        func overlaps(_ a: CGRect, _ b: CGRect) -> Bool {
            let i = a.intersection(b)
            return !i.isNull && i.width > slack && i.height > slack
        }

        for (start, seed) in windows.enumerated() where !used.contains(seed.id) {
            var members = [seed]
            var above = windows[..<start].map(\.frame)
            if above.contains(where: { overlaps($0, seed.frame) }) { continue }

            for other in windows[(start + 1)...] {
                let free = !used.contains(other.id)
                    && !members.contains { overlaps($0.frame, other.frame) }
                    && !above.contains { overlaps($0, other.frame) }
                if free { members.append(other) } else { above.append(other.frame) }
            }

            let covered = members.reduce(CGFloat(0)) { sum, w in
                let i = w.frame.intersection(area)
                return sum + (i.isNull ? 0 : i.width * i.height)
            }
            if members.count >= 2, covered / total >= minCoverage {
                groups.append(members.map(\.id))
                members.forEach { used.insert($0.id) }
            }
        }
        return groups
    }
}
