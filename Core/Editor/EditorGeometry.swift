import CoreGraphics

/// Konversi kanvas ↔ gambar, crop, dan ukuran jendela. Murni, tanpa UI. Semua koordinat
/// berorigin kiri-atas (kanvas `isFlipped`, gambar = piksel `CGImage`).
enum EditorGeometry {
    static let chromeHeight: CGFloat = 44 + 34 + 24
    static let canvasPadding: CGFloat = 24
    static let minWindow = CGSize(width: 940, height: 380)
    static let maxWindow = CGSize(width: 1200, height: 800)

    // MARK: Ukuran jendela

    /// Ukuran konten jendela: gambar aspect-fit di 70% area layar, tidak lebih besar dari 1:1 (pt).
    static func windowSize(imagePixels: CGSize, scale: CGFloat, visibleFrame: CGSize) -> CGSize {
        let pt = CGSize(width: imagePixels.width / max(scale, 1), height: imagePixels.height / max(scale, 1))
        let availableWidth = visibleFrame.width * 0.7 - 2 * canvasPadding
        let availableHeight = visibleFrame.height * 0.7 - chromeHeight - 2 * canvasPadding
        let factor = min(1, availableWidth / max(pt.width, 1), availableHeight / max(pt.height, 1))
        let shown = CGSize(width: pt.width * factor, height: pt.height * factor)
        let width = shown.width + 2 * canvasPadding
        let height = shown.height + 2 * canvasPadding + chromeHeight
        return CGSize(width: min(max(width, minWindow.width), maxWindow.width),
                      height: min(max(height, minWindow.height), maxWindow.height))
    }

    // MARK: Kanvas ↔ gambar

    /// Persegi tempat bagian gambar `visible` (piksel) digambar di dalam `bounds`, aspect-fit dan di tengah.
    static func displayRect(visible: CGRect, in bounds: CGRect, inset: CGFloat = canvasPadding) -> CGRect {
        let area = bounds.insetBy(dx: inset, dy: inset)
        guard visible.width > 0, visible.height > 0, area.width > 0, area.height > 0 else { return .zero }
        let factor = min(area.width / visible.width, area.height / visible.height)
        let size = CGSize(width: visible.width * factor, height: visible.height * factor)
        return CGRect(x: area.midX - size.width / 2, y: area.midY - size.height / 2,
                      width: size.width, height: size.height)
    }

    // MARK: Zoom dan geser

    /// `zoom` 1 = pas di jendela (aspect-fit); lebih besar = diperbesar terhadap pusat area lalu digeser `pan`.
    /// Geser dijepit supaya gambar tidak keluar dari area; bila gambar lebih kecil dari area, tetap di tengah.
    static func displayRect(visible: CGRect, in bounds: CGRect, zoom: CGFloat, pan: CGSize,
                            inset: CGFloat = canvasPadding) -> CGRect {
        let fit = displayRect(visible: visible, in: bounds, inset: inset)
        guard fit != .zero else { return fit }
        let size = CGSize(width: fit.width * max(zoom, 0.01), height: fit.height * max(zoom, 0.01))
        let area = bounds.insetBy(dx: inset, dy: inset)
        let limited = clampedPan(pan, size: size, area: area.size)
        return CGRect(x: area.midX - size.width / 2 + limited.width, y: area.midY - size.height / 2 + limited.height,
                      width: size.width, height: size.height)
    }

    static func clampedPan(_ pan: CGSize, size: CGSize, area: CGSize) -> CGSize {
        let maxX = max(0, (size.width - area.width) / 2), maxY = max(0, (size.height - area.height) / 2)
        return CGSize(width: min(max(pan.width, -maxX), maxX), height: min(max(pan.height, -maxY), maxY))
    }

    /// Zoom baru dengan titik gambar di bawah `anchor` (koordinat kanvas) tetap di tempatnya.
    static func zoomed(visible: CGRect, bounds: CGRect, zoom: CGFloat, pan: CGSize, to newZoom: CGFloat,
                       anchor: CGPoint, inset: CGFloat = canvasPadding) -> (zoom: CGFloat, pan: CGSize) {
        let old = displayRect(visible: visible, in: bounds, zoom: zoom, pan: pan, inset: inset)
        guard old != .zero, zoom > 0 else { return (zoom, pan) }
        let ratio = newZoom / zoom
        // Titik gambar (0…1 pada tampilan) di bawah anchor.
        let u = (anchor.x - old.minX) / old.width, v = (anchor.y - old.minY) / old.height
        let size = CGSize(width: old.width * ratio, height: old.height * ratio)
        let area = bounds.insetBy(dx: inset, dy: inset)
        let minX = anchor.x - u * size.width, minY = anchor.y - v * size.height
        let wanted = CGSize(width: minX + size.width / 2 - area.midX, height: minY + size.height / 2 - area.midY)
        return (newZoom, clampedPan(wanted, size: size, area: area.size))
    }

    static func factor(visible: CGRect, display: CGRect) -> CGFloat {
        visible.width > 0 ? display.width / visible.width : 1
    }

    static func imagePoint(fromCanvas point: CGPoint, display: CGRect, visible: CGRect) -> CGPoint {
        let f = factor(visible: visible, display: display)
        guard f > 0 else { return visible.origin }
        return CGPoint(x: visible.minX + (point.x - display.minX) / f,
                       y: visible.minY + (point.y - display.minY) / f)
    }

    static func canvasPoint(fromImage point: CGPoint, display: CGRect, visible: CGRect) -> CGPoint {
        let f = factor(visible: visible, display: display)
        return CGPoint(x: display.minX + (point.x - visible.minX) * f,
                       y: display.minY + (point.y - visible.minY) * f)
    }

    static func canvasRect(fromImage rect: CGRect, display: CGRect, visible: CGRect) -> CGRect {
        let origin = canvasPoint(fromImage: rect.origin, display: display, visible: visible)
        let f = factor(visible: visible, display: display)
        return CGRect(x: origin.x, y: origin.y, width: rect.width * f, height: rect.height * f)
    }

    /// Bagian `visible` dalam koordinat normal 0…1 (untuk `CALayer.contentsRect`, origin kiri-atas).
    static func normalized(_ visible: CGRect, in size: CGSize) -> CGRect {
        guard size.width > 0, size.height > 0 else { return CGRect(x: 0, y: 0, width: 1, height: 1) }
        return CGRect(x: visible.minX / size.width, y: visible.minY / size.height,
                      width: visible.width / size.width, height: visible.height / size.height)
    }

    // MARK: Clamp dan crop

    static func clamp(_ rect: CGRect, to bounds: CGRect) -> CGRect {
        var result = rect.standardized
        result.size.width = min(result.width, bounds.width)
        result.size.height = min(result.height, bounds.height)
        result.origin.x = min(max(result.minX, bounds.minX), bounds.maxX - result.width)
        result.origin.y = min(max(result.minY, bounds.minY), bounds.maxY - result.height)
        return result
    }

    /// Bingkai baru dari drag di luar bingkai lama; dijepit ke gambar dan berukuran minimal.
    static func newCrop(from start: CGPoint, to end: CGPoint, bounds: CGRect,
                        minSide: CGFloat = EditorLimits.minCropSide) -> CGRect {
        let a = CGPoint(x: min(max(start.x, bounds.minX), bounds.maxX), y: min(max(start.y, bounds.minY), bounds.maxY))
        let b = CGPoint(x: min(max(end.x, bounds.minX), bounds.maxX), y: min(max(end.y, bounds.minY), bounds.maxY))
        var rect = CGRect(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(a.x - b.x), height: abs(a.y - b.y))
        rect.size.width = max(rect.width, minSide)
        rect.size.height = max(rect.height, minSide)
        return clamp(rect, to: bounds)
    }

    static func move(_ rect: CGRect, by delta: CGSize, within bounds: CGRect) -> CGRect {
        clamp(rect.offsetBy(dx: delta.width, dy: delta.height), to: bounds)
    }

    /// Mengubah ukuran dengan menyeret `handle` ke `point` (piksel gambar). `lockAspect` hanya untuk sudut.
    static func resize(_ rect: CGRect, handle: CropHandle, to point: CGPoint, bounds: CGRect,
                       minSide: CGFloat = EditorLimits.minCropSide, lockAspect: Bool = false) -> CGRect {
        var minX = rect.minX, maxX = rect.maxX, minY = rect.minY, maxY = rect.maxY
        let px = min(max(point.x, bounds.minX), bounds.maxX)
        let py = min(max(point.y, bounds.minY), bounds.maxY)
        if handle.movesLeft { minX = min(px, maxX - minSide) }
        if handle.movesRight { maxX = max(px, minX + minSide) }
        if handle.movesTop { minY = min(py, maxY - minSide) }
        if handle.movesBottom { maxY = max(py, minY + minSide) }

        if lockAspect, handle.isCorner, rect.width > 0, rect.height > 0 {
            let aspect = rect.width / rect.height
            var width = maxX - minX
            var height = width / aspect
            // Muat di dalam gambar: kecilkan bila melewati batas vertikal.
            let room = handle.movesTop ? rect.maxY - bounds.minY : bounds.maxY - rect.minY
            if height > room { height = room; width = height * aspect }
            let roomX = handle.movesLeft ? rect.maxX - bounds.minX : bounds.maxX - rect.minX
            if width > roomX { width = roomX; height = width / aspect }
            if width < minSide { width = minSide; height = width / aspect }
            if height < minSide { height = minSide; width = height * aspect }
            minX = handle.movesLeft ? rect.maxX - width : rect.minX
            maxX = minX + width
            minY = handle.movesTop ? rect.maxY - height : rect.minY
            maxY = minY + height
        }
        return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }

    /// Handle di bawah `point` (koordinat kanvas), `rect` juga koordinat kanvas.
    static func handle(at point: CGPoint, in rect: CGRect, tolerance: CGFloat = 9) -> CropHandle? {
        let near: (CGFloat, CGFloat) -> Bool = { abs($0 - $1) <= tolerance }
        let withinX = point.x >= rect.minX - tolerance && point.x <= rect.maxX + tolerance
        let withinY = point.y >= rect.minY - tolerance && point.y <= rect.maxY + tolerance
        guard withinX, withinY else { return nil }
        let left = near(point.x, rect.minX), right = near(point.x, rect.maxX)
        let top = near(point.y, rect.minY), bottom = near(point.y, rect.maxY)
        switch (left, right, top, bottom) {
        case (true, _, true, _): return .topLeft
        case (_, true, true, _): return .topRight
        case (true, _, _, true): return .bottomLeft
        case (_, true, _, true): return .bottomRight
        case (_, _, true, _): return .top
        case (_, _, _, true): return .bottom
        case (true, _, _, _): return .left
        case (_, true, _, _): return .right
        default: return nil
        }
    }

    /// Persegi dari dua titik berseberangan, arah seret apa pun.
    static func rect(from a: CGPoint, to b: CGPoint) -> CGRect {
        CGRect(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(a.x - b.x), height: abs(a.y - b.y))
    }

    /// Target klik minimal `side` pt, diperluas merata ke dua sisi.
    static func hitRect(_ rect: CGRect, minSide side: CGFloat = 12) -> CGRect {
        rect.insetBy(dx: min(0, (rect.width - side) / 2), dy: min(0, (rect.height - side) / 2))
    }

    /// Indeks kotak terkecil (koordinat kanvas) yang memuat `point`, supaya kotak token menang atas kotak barisnya.
    static func smallestHit(at point: CGPoint, in rects: [CGRect]) -> Int? {
        var best: (index: Int, area: CGFloat)?
        for (index, rect) in rects.enumerated() {
            let target = hitRect(rect)
            guard target.contains(point) else { continue }
            let area = target.width * target.height
            if best.map({ area < $0.area }) ?? true { best = (index, area) }
        }
        return best?.index
    }

    /// Pojok kiri-atas lup: kanan-bawah kursor, berbalik bila mepet tepi. `label` = ruang teks di bawah lup.
    static func loupeOrigin(cursor: CGPoint, side: CGFloat, label: CGFloat, gap: CGFloat = 22, in bounds: CGRect) -> CGPoint {
        var origin = CGPoint(x: cursor.x + gap, y: cursor.y + gap)
        if origin.x + side > bounds.maxX { origin.x = cursor.x - gap - side }
        if origin.y + side + label > bounds.maxY { origin.y = cursor.y - gap - side - label }
        return origin
    }

    /// Pembulatan ke piksel utuh di dalam gambar, untuk crop final.
    static func pixelCrop(_ rect: CGRect, in size: CGSize) -> CGRect {
        let bounds = CGRect(origin: .zero, size: size)
        return rect.standardized.integral.intersection(bounds)
    }
}
