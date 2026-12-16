import CoreGraphics

/// Ukuran dan bentuk anotasi (panah, teks, nomor langkah). Murni; dipakai kanvas, hit test, dan hasil akhir.
enum AnnotationMetrics {
    // MARK: Panah dan kotak

    /// Ujung panah dikunci ke kelipatan 45° dari pangkal (panjang tetap).
    static func snapped45(from start: CGPoint, to end: CGPoint) -> CGPoint {
        let dx = end.x - start.x, dy = end.y - start.y
        let length = hypot(dx, dy)
        guard length > 0 else { return end }
        let step = CGFloat.pi / 4
        let angle = (atan2(dy, dx) / step).rounded() * step
        return CGPoint(x: start.x + cos(angle) * length, y: start.y + sin(angle) * length)
    }

    /// Kotak persegi dari pangkal ke arah `end` (sisi = sisi terpanjang).
    static func squareRect(from start: CGPoint, to end: CGPoint) -> CGRect {
        let side = max(abs(end.x - start.x), abs(end.y - start.y))
        let x = end.x >= start.x ? start.x : start.x - side
        let y = end.y >= start.y ? start.y : start.y - side
        return CGRect(x: x, y: y, width: side, height: side)
    }

    /// Kepala panah: ujung, lalu dua sudut pangkal. Garis berhenti di tengah pangkal (`base`).
    static func arrowHead(from start: CGPoint, to end: CGPoint, width: CGFloat) -> (tip: CGPoint, base: CGPoint, left: CGPoint, right: CGPoint) {
        let dx = end.x - start.x, dy = end.y - start.y
        let length = max(hypot(dx, dy), 0.0001)
        let ux = dx / length, uy = dy / length
        let head = min(max(width * 4.5, 10), length)
        let half = head * 0.42
        let base = CGPoint(x: end.x - ux * head, y: end.y - uy * head)
        return (end, base,
                CGPoint(x: base.x - uy * half, y: base.y + ux * half),
                CGPoint(x: base.x + uy * half, y: base.y - ux * half))
    }

}

extension AnnotationKind {
    /// Kotak pembatas (piksel sumber) termasuk tebal garis.
    func bounds(shortSide: CGFloat) -> CGRect {
        let line = EditorLimits.lineWidth(shortSide: shortSide)
        switch self {
        case .pen(let points, let width), .marker(let points, let width):
            return StrokePath.bounds(points).insetBy(dx: -width / 2, dy: -width / 2)
        case .arrow(let from, let to):
            return CGRect(x: min(from.x, to.x), y: min(from.y, to.y), width: abs(from.x - to.x), height: abs(from.y - to.y))
                .insetBy(dx: -line * 2, dy: -line * 2)
        case .rectangle(let rect): return rect.insetBy(dx: -line / 2, dy: -line / 2)
        case .highlight(let rect): return rect
        }
    }

    func translated(by delta: CGSize) -> AnnotationKind {
        func p(_ point: CGPoint) -> CGPoint { CGPoint(x: point.x + delta.width, y: point.y + delta.height) }
        switch self {
        case .pen(let points, let width): return .pen(points: StrokePath.translated(points, by: delta), width: width)
        case .marker(let points, let width): return .marker(points: StrokePath.translated(points, by: delta), width: width)
        case .arrow(let from, let to): return .arrow(from: p(from), to: p(to))
        case .rectangle(let rect): return .rectangle(rect.offsetBy(dx: delta.width, dy: delta.height))
        case .highlight(let rect): return .highlight(rect.offsetBy(dx: delta.width, dy: delta.height))
        }
    }

    /// Apakah `point` mengenai anotasi ini (garis: dekat tepi; kotak sorot, teks, nomor: di dalam).
    func hit(_ point: CGPoint, tolerance: CGFloat, shortSide: CGFloat) -> Bool {
        let line = EditorLimits.lineWidth(shortSide: shortSide)
        switch self {
        case .pen(let points, let width), .marker(let points, let width):
            return StrokePath.distance(from: point, to: points) <= max(width / 2, tolerance)
        case .arrow(let from, let to):
            return StrokePath.distance(from: point, to: [from, to]) <= max(line * 1.5, tolerance)
        case .rectangle(let rect):
            let reach = max(line / 2, tolerance)
            let outer = rect.insetBy(dx: -reach, dy: -reach)
            let inner = rect.insetBy(dx: reach, dy: reach)
            return outer.contains(point) && (inner.width <= 0 || inner.height <= 0 || !inner.contains(point))
        case .highlight(let rect): return rect.insetBy(dx: -tolerance, dy: -tolerance).contains(point)
        }
    }
}
