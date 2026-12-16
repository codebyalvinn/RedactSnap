import CoreGraphics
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

/// Format yang disalin color picker.
enum ColorFormat: String, CaseIterable, Sendable {
    case hex
    case rgb

    func text(for color: RGB8) -> String { self == .hex ? color.hex : color.rgbText }
}

/// Sampling piksel dari gambar hasil render (EDITOR-SPEC §3.5). Murni, tanpa UI.
enum PixelSampler {
    /// Kisi `(2 × radius + 1)²` piksel di sekitar (`x`, `y`), baris atas → bawah. Piksel di luar gambar = `nil`.
    static func grid(in image: CGImage, x: Int, y: Int, radius: Int) -> [RGB8?] {
        let side = radius * 2 + 1
        var data = [UInt8](repeating: 0, count: side * side * 4)
        let drawn: Bool = data.withUnsafeMutableBytes { buffer in
            guard let space = CGColorSpace(name: CGColorSpace.sRGB),
                  let context = CGContext(data: buffer.baseAddress, width: side, height: side, bitsPerComponent: 8,
                                          bytesPerRow: side * 4, space: space,
                                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            context.interpolationQuality = .none
            // Piksel (x, y) kiri-atas jatuh di tengah kisi (ruang pengguna CGContext berasal dari kiri-bawah).
            context.draw(image, in: CGRect(x: -(x - radius), y: -(image.height - 1 - y - radius),
                                           width: image.width, height: image.height))
            return true
        }
        guard drawn else { return [RGB8?](repeating: nil, count: side * side) }
        // Memori bitmap CGContext: baris pertama = baris paling atas.
        return (0..<side).flatMap { row -> [RGB8?] in
            return (0..<side).map { column -> RGB8? in
                let offset = (row * side + column) * 4
                guard data[offset + 3] > 0 else { return nil }
                return RGB8(r: data[offset], g: data[offset + 1], b: data[offset + 2])
            }
        }
    }

    static func sample(_ image: CGImage, x: Int, y: Int) -> RGB8? {
        guard x >= 0, y >= 0, x < image.width, y < image.height else { return nil }
        return grid(in: image, x: x, y: y, radius: 0).first ?? nil
    }

    /// Kisi → gambar kecil untuk lup (diperbesar tanpa interpolasi oleh layer). Piksel kosong = abu-abu.
    static func loupeImage(from grid: [RGB8?], side: Int) -> CGImage? {
        var data = [UInt8](repeating: 255, count: side * side * 4)
        for (index, color) in grid.enumerated() {
            let c = color ?? RGB8(r: 128, g: 128, b: 128)
            data[index * 4] = c.r; data[index * 4 + 1] = c.g; data[index * 4 + 2] = c.b
        }
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let provider = CGDataProvider(data: Data(data) as CFData) else { return nil }
        return CGImage(width: side, height: side, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: side * 4,
                       space: space,
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                       provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
    }
}
