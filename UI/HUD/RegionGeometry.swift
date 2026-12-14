import CoreGraphics

/// Pemetaan kotak piksel ke pratinjau HUD: murni, tanpa UI.
enum RegionGeometry {
    static let minimumHitSide: CGFloat = 12

    static func viewRect(for pixelRect: CGRect, factor: CGFloat) -> CGRect {
        pixelRect.applying(CGAffineTransform(scaleX: factor, y: factor))
    }

    /// Area klik minimal 12×12 pt, berpusat di kotaknya; visualnya tidak ikut membesar.
    static func hitRect(for viewRect: CGRect) -> CGRect {
        viewRect.insetBy(
            dx: min(0, (viewRect.width - minimumHitSide) / 2),
            dy: min(0, (viewRect.height - minimumHitSide) / 2)
        )
    }

    /// Indeks dari paling belakang ke paling depan: baris biasa, token sensitif, lalu baris
    /// yang diblur pengguna (ia menutupi token di dalamnya, jadi harus yang menerima klik).
    static func drawingOrder(of regions: [DetectedRegion]) -> [Int] {
        func layer(_ region: DetectedRegion) -> Int {
            if region.category != nil { return 1 }
            return region.isRedacted ? 2 : 0
        }
        return regions.indices.sorted { (layer(regions[$0]), $0) < (layer(regions[$1]), $1) }
    }

    /// Kotak teratas pada titik pratinjau, mengikuti urutan gambar.
    static func index(at point: CGPoint, in regions: [DetectedRegion], factor: CGFloat) -> Int? {
        drawingOrder(of: regions).last { index in
            hitRect(for: viewRect(for: regions[index].rect, factor: factor)).contains(point)
        }
    }
}
