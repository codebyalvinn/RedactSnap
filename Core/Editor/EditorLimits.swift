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
    static func penWidth(shortSide: CGFloat) -> CGFloat { max(3, shortSide / 220) }
    static func markerWidth(shortSide: CGFloat) -> CGFloat { max(14, shortSide / 45) }
    static func privacyWidth(shortSide: CGFloat) -> CGFloat { max(24, shortSide / 30) }
    static let minRedactionSide: CGFloat = 6
    static let markerAlpha: CGFloat = 0.35

    static let tooLargeTooltip = "Too large to edit (max 24 MP)"
}
