import CoreGraphics

/// Matematika seleksi area: murni, tanpa UI.
enum SelectionGeometry {
    static let minimumSide: CGFloat = 8

    /// Persegi dari dua titik drag (arah apa pun), dikunci di dalam `bounds`.
    static func rect(from start: CGPoint, to end: CGPoint, in bounds: CGRect) -> CGRect {
        let a = clamp(start, to: bounds)
        let b = clamp(end, to: bounds)
        return CGRect(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(a.x - b.x), height: abs(a.y - b.y))
    }

    /// Seleksi yang salah satu sisinya < 8 pt dianggap batal.
    static func isLargeEnough(_ rect: CGRect) -> Bool {
        rect.width >= minimumSide && rect.height >= minimumSide
    }

    /// Koordinat lokal layar → koordinat global AppKit (origin layar bisa negatif).
    static func globalRect(_ local: CGRect, screenFrame: CGRect) -> CGRect {
        local.offsetBy(dx: screenFrame.minX, dy: screenFrame.minY)
    }

    /// Origin label W×H: di bawah pojok kanan bawah seleksi; pindah ke dalam bila mepet tepi.
    static func labelOrigin(size: CGSize, selection: CGRect, bounds: CGRect) -> CGPoint {
        let gap: CGFloat = 4
        let x = min(max(selection.maxX - size.width, bounds.minX), bounds.maxX - size.width)
        var y = selection.minY - size.height - gap
        if y < bounds.minY {
            y = selection.minY + gap
        }
        return CGPoint(x: x, y: y)
    }

    private static func clamp(_ point: CGPoint, to bounds: CGRect) -> CGPoint {
        CGPoint(
            x: min(max(point.x, bounds.minX), bounds.maxX),
            y: min(max(point.y, bounds.minY), bounds.maxY)
        )
    }
}
