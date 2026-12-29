import CoreGraphics

public enum Grid {
    /// Соседняя плитка без переходов по кругу: у края выделение останавливается.
    /// `centers` — центры плиток по горизонтали.
    public static func neighbor(of index: Int, dx: Int, dy: Int, rows: [[Int]], centers: [CGFloat]) -> Int {
        guard let r = rows.firstIndex(where: { $0.contains(index) }),
              let c = rows[r].firstIndex(of: index) else { return index }
        if dy != 0 {
            let target = r + dy
            guard rows.indices.contains(target) else { return index }
            return rows[target].min { abs(centers[$0] - centers[index]) < abs(centers[$1] - centers[index]) } ?? index
        }
        return rows[r][min(max(c + dx, 0), rows[r].count - 1)]
    }

    /// Раскладывает плитки разной ширины по строкам, как Alt+Tab в Windows 11.
    public static func rows(widths: [CGFloat], maxWidth: CGFloat, spacing: CGFloat) -> [[Int]] {
        var rows: [[Int]] = []
        var row: [Int] = []
        var used: CGFloat = 0
        for (index, width) in widths.enumerated() {
            let needed = row.isEmpty ? width : used + spacing + width
            if !row.isEmpty, needed > maxWidth {
                rows.append(row)
                row = [index]
                used = width
            } else {
                row.append(index)
                used = needed
            }
        }
        if !row.isEmpty { rows.append(row) }
        return rows
    }
}
