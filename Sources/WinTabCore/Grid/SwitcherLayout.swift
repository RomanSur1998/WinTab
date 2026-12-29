import CoreGraphics

/// Геометрия переключателя: где лежит каждая плитка и какого размера панель.
/// Координаты — с началом в левом верхнем углу панели.
public struct SwitcherLayout {
    public static let padding: CGFloat = 24, spacing: CGFloat = 16, header: CGFloat = 34, inset: CGFloat = 10
    public static let searchHeight: CGFloat = 44
    public static let hintsHeight: CGFloat = 24, hintsWidth: CGFloat = 720

    public let frames: [CGRect]
    public let rows: [[Int]]
    public let size: CGSize

    public init() {
        frames = []
        rows = []
        size = .zero
    }

    /// `sizes` — размеры того, что показывает плитка (окно или область группы).
    /// Миниатюры уменьшаются, пока панель не поместится на экран.
    public init(sizes: [CGSize], screen: CGSize, preferredThumbHeight: CGFloat, searching: Bool,
                hints: Bool = false) {
        let maxWidth = screen.width * 0.86 - Self.padding * 2
        var thumbHeight = preferredThumbHeight
        var widths: [CGFloat] = []
        var rows: [[Int]] = []
        var height: CGFloat = 0
        repeat {
            widths = sizes.map { size in
                let aspect = size.height > 0 ? size.width / size.height : 1.6
                return min(max(thumbHeight * aspect, 150), thumbHeight * 2.2) + Self.inset * 2
            }
            rows = Grid.rows(widths: widths, maxWidth: maxWidth, spacing: Self.spacing)
            height = CGFloat(rows.count) * (thumbHeight + Self.header + Self.inset)
                + CGFloat(max(rows.count - 1, 0)) * Self.spacing
            thumbHeight -= 10
        } while height > screen.height * 0.85 - Self.padding * 2 && thumbHeight > 60
        thumbHeight += 10

        let rowWidths = rows.map { row in
            row.reduce(0) { $0 + widths[$1] } + Self.spacing * CGFloat(row.count - 1)
        }
        var contentWidth = rowWidths.max() ?? 200
        if searching { contentWidth = max(contentWidth, 420) }
        if hints { contentWidth = max(contentWidth, min(Self.hintsWidth, maxWidth)) }
        let footer = hints ? Self.hintsHeight : 0
        let top = Self.padding + (searching ? Self.searchHeight : 0)
        var frames = Array(repeating: CGRect.zero, count: sizes.count)
        let rowHeight = thumbHeight + Self.header + Self.inset
        for (r, row) in rows.enumerated() {
            var x = Self.padding + (contentWidth - rowWidths[r]) / 2
            for i in row {
                frames[i] = CGRect(x: x, y: top + CGFloat(r) * (rowHeight + Self.spacing),
                                   width: widths[i], height: rowHeight)
                x += widths[i] + Self.spacing
            }
        }
        let emptyNotice: CGFloat = sizes.isEmpty ? 40 : 0
        self.frames = frames
        self.rows = rows
        size = CGSize(width: contentWidth + Self.padding * 2, height: top + height + emptyNotice + footer + Self.padding)
    }

    /// Стрелки вверх/вниз: ближайшая по горизонтали плитка в соседней строке, по кругу.
    public func neighbor(of index: Int, rowStep: Int) -> Int {
        guard let r = rows.firstIndex(where: { $0.contains(index) }) else { return index }
        let target = rows[(r + rowStep + rows.count) % rows.count]
        let x = frames[index].midX
        return target.min { abs(frames[$0].midX - x) < abs(frames[$1].midX - x) } ?? index
    }

    /// Для трекпада и колеса: шаг по сетке с остановкой у краёв.
    public func clampedNeighbor(of index: Int, dx: Int, dy: Int) -> Int {
        let centers = frames.map(\.midX)
        // Диагональ: сначала переходим на строку, затем на соседа в ней.
        let inRow = Grid.neighbor(of: index, dx: 0, dy: dy, rows: rows, centers: centers)
        return Grid.neighbor(of: inRow, dx: dx, dy: 0, rows: rows, centers: centers)
    }
}
