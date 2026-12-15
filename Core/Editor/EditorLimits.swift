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

    static let tooLargeTooltip = "Too large to edit (max 24 MP)"
}
