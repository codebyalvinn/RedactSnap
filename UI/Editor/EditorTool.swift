/// Alat editor. Sensor: `box` (Blur/Pixelate/Solid Bar) dan `privacy` (pena blur). Anotasi: `pen`, `marker`.
/// `text` = salin teks hasil OCR (tanpa teks tersensor).
enum EditorTool: Equatable {
    case select
    case crop
    case box
    case privacy
    case pen
    case marker
    case text

    /// Alat yang menggambar dengan kursor silang.
    var drawsOnCanvas: Bool { self == .box || self == .privacy || self == .pen || self == .marker }
}
