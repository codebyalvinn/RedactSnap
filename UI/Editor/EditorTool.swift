/// Alat editor. Sensor: `box` (Blur/Pixelate/Solid Bar) dan `privacy` (pena blur). Anotasi: `pen`, `marker`.
/// `textBlur` = sensor kata terpilih. `text` = salin teks hasil OCR (tanpa teks tersensor).
enum EditorTool: Equatable {
    case select
    case crop
    case box
    case privacy
    case pen
    case marker
    case text
    /// Sensor Teks: pilih kata hasil OCR lalu kata itu disensor.
    case textBlur
    /// Pipet: ambil warna piksel hasil render (hex / RGB).
    case picker
    /// Anotasi: panah, kotak garis, sorot.
    case arrow
    case rectangle
    case highlight

    /// Alat yang menggambar dengan kursor silang.
    var isTextTool: Bool { self == .text || self == .textBlur }

    var drawsOnCanvas: Bool {
        switch self {
        case .box, .privacy, .pen, .marker, .arrow, .rectangle, .highlight: return true
        default: return false
        }
    }

    /// Alat yang menaruh anotasi dengan warna palet.
    var usesPalette: Bool {
        switch self {
        case .pen, .marker, .arrow, .rectangle, .highlight: return true
        default: return false
        }
    }
}
