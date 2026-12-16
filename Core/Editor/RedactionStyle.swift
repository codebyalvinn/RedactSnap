/// Gaya sensor manual (dipakai mulai H5S2).
enum RedactionStyle: String, Equatable, Sendable, CaseIterable {
    case blur
    case pixelate
    case solidBar

    var title: String {
        switch self {
        case .blur: return "Blur"
        case .pixelate: return "Pixelate"
        case .solidBar: return "Solid Bar"
        }
    }
}
