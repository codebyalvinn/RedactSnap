import CoreGraphics

/// Satu kotak pada gambar. Sengaja tidak menyimpan teks hasil OCR.
struct DetectedRegion: Equatable, Sendable {
    /// Piksel `CGImage`, origin kiri-atas.
    let rect: CGRect
    /// `nil` = baris teks biasa.
    let category: SensitiveCategory?
    var isRedacted: Bool
}
