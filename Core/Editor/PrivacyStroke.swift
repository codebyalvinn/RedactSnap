import CoreGraphics
import Foundation

/// Goresan "pena privasi": area di bawahnya diburamkan. Koordinat piksel gambar sumber.
struct PrivacyStroke: Equatable, Identifiable, Sendable {
    let id: UUID
    var points: [CGPoint]
    /// Tebal goresan (piksel sumber).
    var width: CGFloat

    /// Kotak penutup per ruas, dipakai untuk memastikan teks di bawah goresan tidak ikut tersalin.
    var coverRects: [CGRect] {
        let pad = width / 2
        guard points.count > 1 else {
            return points.map { CGRect(x: $0.x - pad, y: $0.y - pad, width: width, height: width) }
        }
        return zip(points, points.dropFirst()).map { a, b in
            CGRect(x: min(a.x, b.x) - pad, y: min(a.y, b.y) - pad,
                   width: abs(a.x - b.x) + width, height: abs(a.y - b.y) + width)
        }
    }

    var bounds: CGRect { StrokePath.bounds(points).insetBy(dx: -width / 2, dy: -width / 2) }
}
