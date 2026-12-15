import CoreGraphics

/// Jenis anotasi (dipakai mulai H5S4). Teks hanya ada di memori, tidak pernah di-log.
enum AnnotationKind: Equatable, Sendable {
    /// Pena biasa dan marker (goresan bebas). Titik dalam piksel gambar sumber.
    case pen(points: [CGPoint], width: CGFloat)
    case marker(points: [CGPoint], width: CGFloat)
    case arrow(from: CGPoint, to: CGPoint)
    case rectangle(CGRect)
    case highlight(CGRect)
    case text(String, origin: CGPoint)
    case step(Int, center: CGPoint)
}
