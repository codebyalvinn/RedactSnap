import CoreGraphics

/// Jalur goresan halus dari titik-titik mouse (kurva kuadrat melalui titik tengah). Dipakai kanvas,
/// maskers blur, dan hasil akhir, supaya pratinjau dan hasil sama persis.
enum StrokePath {
    /// Titik yang berdekatan (< `minimumDistance`) dibuang agar jalur tidak bergerigi.
    static func thinned(_ points: [CGPoint], minimumDistance: CGFloat) -> [CGPoint] {
        guard var last = points.first else { return [] }
        var result = [last]
        for point in points.dropFirst() where hypot(point.x - last.x, point.y - last.y) >= minimumDistance {
            result.append(point)
            last = point
        }
        if let end = points.last, result.last != end { result.append(end) }
        return result
    }

    static func path(_ points: [CGPoint]) -> CGPath {
        let path = CGMutablePath()
        guard let first = points.first else { return path }
        path.move(to: first)
        if points.count == 1 {
            // Satu klik = titik bulat (garis nol-panjang dengan ujung bulat).
            path.addLine(to: first)
        } else if points.count == 2 {
            path.addLine(to: points[1])
        } else {
            for index in 1..<points.count - 1 {
                let mid = CGPoint(x: (points[index].x + points[index + 1].x) / 2,
                                  y: (points[index].y + points[index + 1].y) / 2)
                path.addQuadCurve(to: mid, control: points[index])
            }
            path.addLine(to: points[points.count - 1])
        }
        return path
    }

    static func translated(_ points: [CGPoint], by delta: CGSize) -> [CGPoint] {
        points.map { CGPoint(x: $0.x + delta.width, y: $0.y + delta.height) }
    }

    /// Jarak titik ke garis patah (piksel yang sama dengan `points`).
    static func distance(from point: CGPoint, to points: [CGPoint]) -> CGFloat {
        guard var previous = points.first else { return .greatestFiniteMagnitude }
        if points.count == 1 { return hypot(point.x - previous.x, point.y - previous.y) }
        var best = CGFloat.greatestFiniteMagnitude
        for next in points.dropFirst() {
            best = min(best, segmentDistance(point, previous, next))
            previous = next
        }
        return best
    }

    private static func segmentDistance(_ p: CGPoint, _ a: CGPoint, _ b: CGPoint) -> CGFloat {
        let dx = b.x - a.x, dy = b.y - a.y
        let lengthSquared = dx * dx + dy * dy
        guard lengthSquared > 0 else { return hypot(p.x - a.x, p.y - a.y) }
        let t = min(max(((p.x - a.x) * dx + (p.y - a.y) * dy) / lengthSquared, 0), 1)
        return hypot(p.x - (a.x + t * dx), p.y - (a.y + t * dy))
    }

    static func bounds(_ points: [CGPoint]) -> CGRect {
        guard let first = points.first else { return .null }
        var minX = first.x, maxX = first.x, minY = first.y, maxY = first.y
        for p in points { minX = min(minX, p.x); maxX = max(maxX, p.x); minY = min(minY, p.y); maxY = max(maxY, p.y) }
        return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }
}
