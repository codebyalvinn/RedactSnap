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

    /// Ukuran saat di-hover (HUD Quick): jauh lebih besar dari `expanded` bawaan supaya teks kecil terbaca.
    static let hoverMaxWidth: CGFloat = 680
    static let hoverLandscapeMaxHeight: CGFloat = 460
    static let hoverPortraitMaxHeight: CGFloat = 620

    /// Skala aspect-fit (piksel → pt); gambar kecil tidak diperbesar. `enlarged` = ukuran hover Quick-HUD.
    static func factor(pixels: CGSize, availableHeight: CGFloat, expanded: Bool = true, enlarged: Bool = false) -> CGFloat {
        guard pixels.width > 0, pixels.height > 0 else { return 1 }
        let portrait = pixels.height > pixels.width
        let limit: CGFloat, width: CGFloat
        if !expanded {
            limit = portrait ? compactPortraitMaxHeight : compactLandscapeMaxHeight
            width = compactMaxWidth
        } else if enlarged {
            limit = portrait ? hoverPortraitMaxHeight : hoverLandscapeMaxHeight
            width = hoverMaxWidth
        } else {
            limit = portrait ? portraitMaxHeight : landscapeMaxHeight
            width = maxPreviewWidth
        }
        return min(width / pixels.width, min(limit, availableHeight) / pixels.height, enlarged && expanded ? 2 : 1)
    }

    static func previewSize(pixels: CGSize, availableHeight: CGFloat, expanded: Bool = true, enlarged: Bool = false) -> CGSize {
        let factor = factor(pixels: pixels, availableHeight: availableHeight, expanded: expanded, enlarged: enlarged)
        return CGSize(width: pixels.width * factor, height: pixels.height * factor)
    }

    /// Jendela yang menempel di `anchor` (pojok kanan-bawah) dan tidak keluar dari `area`.
    static func anchoredFrame(size: CGSize, anchor: CGPoint, area: CGRect?) -> CGRect {
        var frame = CGRect(x: anchor.x - size.width, y: anchor.y, width: size.width, height: size.height)
        guard let area else { return frame }
        frame.origin.x = min(max(frame.minX, area.minX), area.maxX - size.width)
        frame.origin.y = min(max(frame.minY, area.minY), area.maxY - size.height)
        return frame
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
