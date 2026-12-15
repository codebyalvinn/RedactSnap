import CoreGraphics

/// Kotak OCR otomatis di mode `live`. Sengaja tidak menyimpan teks hasil OCR.
struct AutoRegionState: Equatable, Identifiable, Sendable {
    let id: Int
    /// Piksel gambar sumber, origin kiri-atas.
    let rect: CGRect
    let category: SensitiveCategory?
    var isRedacted: Bool

    init(id: Int, region: DetectedRegion) {
        self.id = id
        rect = region.rect
        category = region.category
        isRedacted = region.isRedacted
    }
}
