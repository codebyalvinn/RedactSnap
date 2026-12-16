import CoreGraphics

/// Batas ukuran dan jumlah item editor (EDITOR-SPEC §6).
enum EditorLimits {
    static let maxPixels = 24_000_000
    static let maxSide = 8192
    static let maxItems = 200
    /// Sisi terpanjang pratinjau (px).
    static let previewMaxSide = 2400
    static let minCropSide: CGFloat = 16

    static func canEdit(pixelWidth: Int, pixelHeight: Int) -> Bool {
        pixelWidth > 0 && pixelHeight > 0
            && pixelWidth * pixelHeight <= maxPixels
            && max(pixelWidth, pixelHeight) <= maxSide
    }

    static func canEdit(_ size: CGSize) -> Bool {
        canEdit(pixelWidth: Int(size.width), pixelHeight: Int(size.height))
    }

    /// Ukuran default mengikuti sisi pendek gambar, bukan zoom jendela.
    static func penWidth(shortSide: CGFloat) -> CGFloat { max(4, shortSide / 150) }
    static func markerWidth(shortSide: CGFloat) -> CGFloat { max(18, shortSide / 35) }
    static func privacyWidth(shortSide: CGFloat) -> CGFloat { max(28, shortSide / 24) }
    /// Panah dan kotak garis (EDITOR-SPEC §3.4).
    static func lineWidth(shortSide: CGFloat) -> CGFloat { max(3, shortSide / 220) }
    static func textHeight(shortSide: CGFloat) -> CGFloat { max(14, shortSide / 40) }
    static func stepDiameter(shortSide: CGFloat) -> CGFloat { max(22, shortSide / 30) }
    static let maxTextLength = 200
    static let minShapeSide: CGFloat = 4
    /// Pengali ukuran dari slider (0,5×–4×) terhadap ukuran default.
    static let sizeRange: ClosedRange<Double> = 0.5...4
    static let minRedactionSide: CGFloat = 6
    static let markerAlpha: CGFloat = 0.35

    static let tooLargeTooltip = "Too large to edit (max 24 MP)"
}
