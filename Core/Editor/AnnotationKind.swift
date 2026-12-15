import CoreGraphics

/// Jenis anotasi (dipakai mulai H5S4). Teks hanya ada di memori, tidak pernah di-log.
enum AnnotationKind: Equatable, Sendable {
    case arrow(from: CGPoint, to: CGPoint)
    case rectangle(CGRect)
    case highlight(CGRect)
    case text(String, origin: CGPoint)
    case step(Int, center: CGPoint)
}
