import CoreGraphics

/// Lima warna tanda (konten gambar, bukan chrome UI). Indeks 1–5 = tombol `1`–`5`. Tanpa ungu/pink.
enum AnnotationPalette {
    static let count = 5
    static let defaultPen = 1
    static let defaultMarker = 3

    /// RGB 0…1 per indeks (1-based).
    static func rgb(_ index: Int) -> (r: CGFloat, g: CGFloat, b: CGFloat) {
        switch index {
        case 2: return Brand.Hex.rgb(Brand.Hex.blue)
        case 3: return Brand.Hex.rgb(Brand.Hex.yellow)
        case 4: return Brand.Hex.rgb(Brand.Hex.green)
        case 5: return Brand.Hex.rgb(Brand.Hex.ink)
        default: return Brand.Hex.rgb(Brand.Hex.red)
        }
    }

    static func color(_ index: Int, alpha: CGFloat = 1) -> CGColor {
        let c = rgb(min(max(index, 1), count))
        return CGColor(srgbRed: c.r, green: c.g, blue: c.b, alpha: alpha)
    }

    static let names = ["Red", "Blue", "Yellow", "Green", "Dark"]
}
