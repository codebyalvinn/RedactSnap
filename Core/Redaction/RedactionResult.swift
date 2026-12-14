import CoreGraphics

struct RedactionResult: Sendable {
    let outcome: RedactionOutcome
    /// Gambar final, sama persis dengan yang ditulis ke clipboard.
    let image: CGImage
    let payload: PasteboardWriter.Payload
}
