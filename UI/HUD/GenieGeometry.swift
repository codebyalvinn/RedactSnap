import CoreGraphics

/// Bentuk efek Genie: jendela diiris, irisan terdekat ke tujuan bergerak lebih dulu
/// sehingga sisinya melengkung seperti corong. Murni, tanpa UI.
enum GenieGeometry {
    /// Seberapa jauh irisan terjauh tertinggal.
    private static let stagger: CGFloat = 0.4
    private static let collapsedSide: CGFloat = 2

    /// Titik tujuan Genie untuk ikon menu bar: tengah-bawah ikon (koordinat layar AppKit).
    static func destination(statusItemFrame frame: CGRect) -> CGPoint {
        CGPoint(x: frame.midX, y: frame.minY)
    }

    /// Titik tujuan Genie untuk Quick-HUD dan Recall HUD: pojok kanan-bawah area layar yang bisa dipakai.
    static func destination(cornerOf visibleFrame: CGRect) -> CGPoint {
        CGPoint(x: visibleFrame.maxX, y: visibleFrame.minY)
    }

    /// Kotak gambar drag di sekitar titik lepas, sebagai asal Genie menuju ikon menu bar.
    static func dropRect(around point: CGPoint, aspect: CGFloat, maxSide: CGFloat = 150) -> CGRect {
        let aspect = max(aspect, 0.01)
        let size = aspect >= 1 ? CGSize(width: maxSide, height: maxSide / aspect)
                               : CGSize(width: maxSide * aspect, height: maxSide)
        return CGRect(x: point.x - size.width / 2, y: point.y - size.height / 2, width: size.width, height: size.height)
    }

    /// Irisan tegak bila tujuan lebih ke samping, mendatar bila lebih ke atas/bawah.
    static func isHorizontalMotion(from source: CGRect, to target: CGPoint) -> Bool {
        abs(target.x - source.midX) / max(source.width, 1) > abs(target.y - source.midY) / max(source.height, 1)
    }

    /// Posisi irisan ke-`index` pada `progress` 0…1. Irisan bertetangga berbagi tepi,
    /// sehingga tidak pernah muncul celah.
    static func slice(_ index: Int, of count: Int, source: CGRect, target: CGPoint, progress: CGFloat) -> CGRect {
        let horizontal = isHorizontalMotion(from: source, to: target)
        let low = horizontal ? source.minX : source.minY
        let length = horizontal ? source.width : source.height
        let crossLength = horizontal ? source.height : source.width
        let crossCentre = horizontal ? source.midY : source.midX
        let mainTarget = horizontal ? target.x : target.y
        let crossTarget = horizontal ? target.y : target.x
        let towardsEnd = mainTarget > low + length / 2

        // Kemajuan di satu titik sepanjang sumbu gerak: yang dekat tujuan lebih dulu.
        func local(_ position: CGFloat) -> CGFloat {
            let delay = (towardsEnd ? 1 - position : position) * stagger
            return clamp((progress - delay) / (1 - stagger))
        }
        func edge(_ position: CGFloat) -> CGFloat {
            let start = low + position * length
            return start + (mainTarget - start) * ease(local(position))
        }

        let first = edge(CGFloat(index) / CGFloat(count))
        let second = edge(CGFloat(index + 1) / CGFloat(count))
        let squeeze = ease(clamp(local((CGFloat(index) + 0.5) / CGFloat(count)) * 1.5))
        let cross = crossLength + (collapsedSide - crossLength) * squeeze
        let centre = crossCentre + (crossTarget - crossCentre) * squeeze
        let span = max(abs(second - first), 0.01)

        return horizontal
            ? CGRect(x: min(first, second), y: centre - cross / 2, width: span, height: cross)
            : CGRect(x: centre - cross / 2, y: min(first, second), width: cross, height: span)
    }

    private static func clamp(_ value: CGFloat) -> CGFloat { min(max(value, 0), 1) }

    private static func ease(_ value: CGFloat) -> CGFloat { value * value * (3 - 2 * value) }
}
