import Foundation

/// Satu warna 8-bit sRGB hasil sampling piksel.
struct RGB8: Equatable, Sendable {
    let r: UInt8
    let g: UInt8
    let b: UInt8

    /// `#RRGGBB`, huruf besar.
    var hex: String { String(format: "#%02X%02X%02X", r, g, b) }
    /// `rgb(59, 133, 226)`.
    var rgbText: String { "rgb(\(r), \(g), \(b))" }
}
