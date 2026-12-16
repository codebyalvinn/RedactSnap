import AppKit
import SwiftUI

/// Palet yang selaras dengan landing page: latar putih lembut, satu aksen biru, hijau untuk "berhasil".
/// Satu-satunya tempat nilai warna ditulis; file lain memakai token di sini.
enum Brand {
    /// Biru untuk teks, ikon, dan tombol: ≥ 4,5:1 di latar terang; lebih terang di mode gelap.
    /// Increase Contrast: lebih gelap/terang lagi.
    static let blue = dynamic(light: Hex.deepBlue, dark: 0x5B9BF0, lightContrast: 0x1F5FB3, darkContrast: 0x8DBBFF)
    /// Isian di bawah teks putih (tombol utama, alat aktif), ≥ 4,5:1 di kedua mode.
    static let fill = dynamic(light: Hex.deepBlue, dark: Hex.deepBlue, lightContrast: 0x1F5FB3, darkContrast: 0x1F5FB3)
    /// Biru muda untuk latar lembut dan ikon.
    static let lightBlue = dynamic(light: 0xC5D7F1, dark: 0x3A5E91)
    static let green = Color(nsColor: NSColor(hex: Hex.green))
    /// Merah hanya untuk kotak yang diblur dan pesan error.
    static let danger = Color(nsColor: NSBrand.danger)
    /// Peringatan: tidak ada yang disalin, perubahan akan dibuang.
    static let warning = Color(nsColor: .systemOrange)
    /// Kotak yang dibuka dan snap tanpa temuan.
    static let neutral = Color(nsColor: NSBrand.neutral)
    /// Putih lembut landing page di atas kaca (mode terang saja).
    static let paper = Color(nsColor: NSColor(name: nil) { appearance in
        appearance.isDark ? .clear : NSColor(hex: 0xFBFBFD).withAlphaComponent(0.6)
    })

    /// Nilai mentah yang juga dipakai sebagai isi gambar (anotasi, Solid Bar), jadi tidak ikut Light/Dark.
    enum Hex {
        static let blue: UInt32 = 0x3C85E2
        static let deepBlue: UInt32 = 0x2F6FC6
        static let green: UInt32 = 0x74CB79
        static let red: UInt32 = 0xE5484D
        static let yellow: UInt32 = 0xF5C518
        static let ink: UInt32 = 0x262629

        /// RGB 0…1.
        static func rgb(_ hex: UInt32) -> (r: CGFloat, g: CGFloat, b: CGFloat) {
            (CGFloat((hex >> 16) & 0xFF) / 255, CGFloat((hex >> 8) & 0xFF) / 255, CGFloat(hex & 0xFF) / 255)
        }
    }

    private static func dynamic(light: UInt32, dark: UInt32,
                                lightContrast: UInt32? = nil, darkContrast: UInt32? = nil) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let (normal, high) = appearance.isDark ? (dark, darkContrast) : (light, lightContrast)
            return NSColor(hex: appearance.isHighContrast ? high ?? normal : normal)
        })
    }
}

/// Token yang sama untuk layer AppKit.
enum NSBrand {
    /// Aksen di atas tangkapan layar (pilihan, kata): tetap sama di Light/Dark karena latarnya gambar.
    static let canvasAccent = NSColor(hex: Brand.Hex.blue)
    static let ink = NSColor(hex: Brand.Hex.ink)
    static let danger = NSColor.systemRed
    static let neutral = NSColor.systemGray
    static let permissionDot = NSColor.systemYellow
}

extension NSAppearance {
    var isDark: Bool { bestMatch(from: [.darkAqua, .aqua]) == .darkAqua }

    /// Dari setelan sistem, bukan nama appearance: SwiftUI memberi varian biasa saat mengambil warna dinamis.
    var isHighContrast: Bool {
        NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast || AccessibilityOverrides.increaseContrast
    }
}

extension NSColor {
    convenience init(hex: UInt32) {
        let color = Brand.Hex.rgb(hex)
        self.init(srgbRed: color.r, green: color.g, blue: color.b, alpha: 1)
    }
}

extension Color {
    /// Warna dari data (palet anotasi, piksel di bawah pipet).
    init(rgb color: (r: CGFloat, g: CGFloat, b: CGFloat)) {
        self.init(.sRGB, red: color.r, green: color.g, blue: color.b, opacity: 1)
    }
}
