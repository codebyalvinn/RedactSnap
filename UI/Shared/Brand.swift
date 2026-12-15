import AppKit
import SwiftUI

/// Palet yang selaras dengan landing page: latar putih lembut, satu aksen biru, hijau untuk "berhasil".
enum Brand {
    /// Biru tombol utama di landing page; sedikit lebih terang di mode gelap agar tetap terbaca.
    static let blue = dynamic(light: 0x3C85E2, dark: 0x5B9BF0)
    /// Biru muda untuk latar lembut dan ikon.
    static let lightBlue = dynamic(light: 0xC5D7F1, dark: 0x3A5E91)
    static let green = Color(hex: 0x74CB79)
    /// Putih lembut landing page di atas kaca (mode terang saja).
    static let paper = Color(nsColor: NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            ? .clear : NSColor(srgbRed: 0xFB / 255, green: 0xFB / 255, blue: 0xFD / 255, alpha: 0.6)
    })

    private static func dynamic(light: UInt32, dark: UInt32) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            return NSColor(hex: isDark ? dark : light)
        })
    }
}

extension NSColor {
    convenience init(hex: UInt32) {
        self.init(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(nsColor: NSColor(hex: hex))
    }
}
