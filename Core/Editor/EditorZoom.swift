import CoreGraphics

/// Hubungan zoom (1 = pas di jendela) dengan persen ukuran asli (100% = 1 piksel gambar per piksel layar). Murni.
enum EditorZoom {
    static let maxPercent: CGFloat = 800
    static let step: CGFloat = 1.25

    /// `fit` = titik kanvas per piksel gambar saat pas; `scale` = piksel layar per titik.
    static func percent(zoom: CGFloat, fit: CGFloat, scale: CGFloat) -> Int {
        Int((fit * zoom * scale * 100).rounded())
    }

    static func maxZoom(fit: CGFloat, scale: CGFloat) -> CGFloat {
        max(1, (maxPercent / 100 / scale) / max(fit, 0.0001))
    }

    static func actualSizeZoom(fit: CGFloat, scale: CGFloat) -> CGFloat {
        1 / scale / max(fit, 0.0001)
    }

    static func clamped(_ zoom: CGFloat, fit: CGFloat, scale: CGFloat) -> CGFloat {
        min(max(zoom, 1), maxZoom(fit: fit, scale: scale))
    }
}
