import CoreGraphics

/// Lima warna tanda (konten gambar, bukan chrome UI). Indeks 1–5 = tombol `1`–`5`. Tanpa ungu/pink.
enum AnnotationPalette {
    static let count = 5
    static let defaultPen = 1
    static let defaultMarker = 3

    /// RGB 0…1 per indeks (1-based).
    static func rgb(_ index: Int) -> (r: CGFloat, g: CGFloat, b: CGFloat) {
        switch index {
        case 2: return (0x3C / 255, 0x85 / 255, 0xE2 / 255)   // biru
        case 3: return (0xF5 / 255, 0xC5 / 255, 0x18 / 255)   // kuning
        case 4: return (0x74 / 255, 0xCB / 255, 0x79 / 255)   // hijau
        case 5: return (0x26 / 255, 0x26 / 255, 0x29 / 255)   // gelap
        default: return (0xE5 / 255, 0x48 / 255, 0x4D / 255)  // merah
        }
    }

    static func color(_ index: Int, alpha: CGFloat = 1) -> CGColor {
        let c = rgb(min(max(index, 1), count))
        return CGColor(srgbRed: c.r, green: c.g, blue: c.b, alpha: alpha)
    }

    static let names = ["Red", "Blue", "Yellow", "Green", "Dark"]
}
