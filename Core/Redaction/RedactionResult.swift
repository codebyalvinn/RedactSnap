import CoreGraphics

/// Hasil satu render. `original` dan `regions` dipakai untuk toggle selama HUD terbuka.
struct RedactionResult: Sendable {
    let original: CGImage
    let regions: [DetectedRegion]
    let scale: CGFloat
    let outcome: RedactionOutcome
    /// Gambar final, sama persis dengan yang ditulis ke clipboard.
    let image: CGImage
    let payload: PasteboardWriter.Payload
}

extension RedactionResult {
    var redactedCount: Int { outcome.redactedCount }
}
