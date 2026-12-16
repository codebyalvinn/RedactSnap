import SwiftUI

/// Garis tepi banyak kotak sebagai satu jalur. Garis jatuh di dalam kotak, sama dengan `strokeBorder` bersudut 3 pt.
struct RegionOutlines: Shape {
    let rects: [CGRect]
    let lineWidth: CGFloat

    func path(in _: CGRect) -> Path {
        var path = Path()
        for rect in rects {
            let inner = rect.insetBy(dx: lineWidth / 2, dy: lineWidth / 2)
            guard !inner.isNull, inner.width > 0, inner.height > 0 else { continue }
            let radius = min(max(3 - lineWidth / 2, 0), inner.width / 2, inner.height / 2)
            path.addRoundedRect(in: inner, cornerSize: CGSize(width: radius, height: radius))
        }
        return path
    }
}
