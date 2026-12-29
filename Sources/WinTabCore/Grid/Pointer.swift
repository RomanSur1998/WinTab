import CoreGraphics

/// Выбор плитки «указателем», которым управляют пальцы.
public enum Pointer {
    /// Не выпускает точку за центры крайних плиток, чтобы обратное движение срабатывало сразу.
    public static func clamp(_ point: CGPoint, to frames: [CGRect]) -> CGPoint {
        guard !frames.isEmpty else { return point }
        let xs = frames.map(\.midX), ys = frames.map(\.midY)
        return CGPoint(x: min(max(point.x, xs.min()!), xs.max()!), y: min(max(point.y, ys.min()!), ys.max()!))
    }

    /// Ближайшая к точке плитка. `hysteresis` не даёт выделению дрожать на границе.
    public static func pick(_ point: CGPoint, current: Int, frames: [CGRect], hysteresis: CGFloat = 14) -> Int {
        func distance(_ r: CGRect) -> CGFloat {
            hypot(max(r.minX - point.x, 0, point.x - r.maxX), max(r.minY - point.y, 0, point.y - r.maxY))
        }
        guard let best = frames.indices.min(by: { distance(frames[$0]) < distance(frames[$1]) }) else { return current }
        guard frames.indices.contains(current) else { return best }
        return distance(frames[current]) - distance(frames[best]) > hysteresis ? best : current
    }

    /// Ускорение, как у системного указателя. `length` — путь за одно событие в долях ширины трекпада.
    /// Кривая без изломов: переход от точного движения к быстрому не ощущается ступенькой.
    public static func acceleration(_ length: CGFloat) -> CGFloat {
        let t = min(max((length - 0.003) / 0.027, 0), 1)
        return 0.6 + 1.2 * t * t * (3 - 2 * t)
    }

    /// Сглаживает дрожь касаний: каждое событие смешивается с предыдущими.
    public struct Smoother {
        private var last = CGVector.zero
        public init() {}
        public mutating func reset() { last = .zero }
        public mutating func smooth(_ delta: CGVector, weight: CGFloat = 0.55) -> CGVector {
            last = CGVector(dx: last.dx + (delta.dx - last.dx) * weight, dy: last.dy + (delta.dy - last.dy) * weight)
            return last
        }
    }
}
