import CoreGraphics

/// Ukuran Quick-HUD: jendela mengikuti rasio gambar dengan bezel tipis. Murni, tanpa UI.
enum HUDLayout {
    static let padding: CGFloat = 6
    static let spacing: CGFloat = 4
    static let headerHeight: CGFloat = 30
    static let cornerRadius: CGFloat = 14
    /// Sudut pratinjau konsentris dengan sudut jendela.
    static let previewCornerRadius: CGFloat = 9
    static let maxPreviewWidth: CGFloat = 420
    static let landscapeMaxHeight: CGFloat = 280
    /// Gambar potret boleh lebih tinggi agar tidak menyisakan ruang kosong di kiri-kanan.
    static let portraitMaxHeight: CGFloat = 440
    static let minContentWidth: CGFloat = 200
    static let statusOnlyWidth: CGFloat = 320

    /// Ukuran ringkas (seperti pratinjau screenshot bawaan macOS); membesar ke ukuran penuh saat di-hover.
    static let compactMaxWidth: CGFloat = 220
    static let compactLandscapeMaxHeight: CGFloat = 140
    static let compactPortraitMaxHeight: CGFloat = 220

    /// Skala aspect-fit (piksel → pt); gambar kecil tidak diperbesar.
    static func factor(pixels: CGSize, availableHeight: CGFloat, expanded: Bool = true) -> CGFloat {
        guard pixels.width > 0, pixels.height > 0 else { return 1 }
        let portrait = pixels.height > pixels.width
        let limit = expanded ? (portrait ? portraitMaxHeight : landscapeMaxHeight)
                             : (portrait ? compactPortraitMaxHeight : compactLandscapeMaxHeight)
        let width = expanded ? maxPreviewWidth : compactMaxWidth
        return min(width / pixels.width, min(limit, availableHeight) / pixels.height, 1)
    }

    static func previewSize(pixels: CGSize, availableHeight: CGFloat, expanded: Bool = true) -> CGSize {
        let factor = factor(pixels: pixels, availableHeight: availableHeight, expanded: expanded)
        return CGSize(width: pixels.width * factor, height: pixels.height * factor)
    }

    static func contentWidth(previewWidth: CGFloat) -> CGFloat {
        max(previewWidth, minContentWidth)
    }

    /// Letak pratinjau di layar (koordinat AppKit, asal kiri bawah) untuk jendela `panel`.
    static func previewFrame(in panel: CGRect, preview: CGSize) -> CGRect {
        CGRect(x: panel.minX + (panel.width - preview.width) / 2,
               y: panel.maxY - padding - headerHeight - spacing - preview.height,
               width: preview.width, height: preview.height)
    }
}
