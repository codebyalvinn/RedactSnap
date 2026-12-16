import CoreGraphics

/// Jenis anotasi.
enum AnnotationKind: Equatable, Sendable {
    /// Pena biasa dan marker (goresan bebas). Titik dalam piksel gambar sumber.
    case pen(points: [CGPoint], width: CGFloat)
    case marker(points: [CGPoint], width: CGFloat)
    case arrow(from: CGPoint, to: CGPoint)
    case rectangle(CGRect)
    case highlight(CGRect)

    /// Seretan terlalu pendek dianggap klik meleset dan tidak menambah bentuk.
    var isLargeEnough: Bool {
        let minSide = EditorLimits.minShapeSide
        switch self {
        case .arrow(let from, let to): return hypot(from.x - to.x, from.y - to.y) >= minSide
        case .rectangle(let rect), .highlight(let rect): return rect.width >= minSide && rect.height >= minSide
        case .pen, .marker: return true
        }
    }
}
