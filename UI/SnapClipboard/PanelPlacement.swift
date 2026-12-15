import CoreGraphics

/// Letak panel menu bar (koordinat layar AppKit, asal kiri bawah). Murni, tanpa UI.
enum PanelPlacement {
    static let gap: CGFloat = 8
    static let margin: CGFloat = 8

    /// Shelf: tengah horizontal di bawah ikon, 8 pt di bawah menu bar, dijepit ke layar.
    static func shelfFrame(size: CGSize, statusItem: CGRect, visible: CGRect) -> CGRect {
        var x = statusItem.midX - size.width / 2
        x = min(max(x, visible.minX + margin), visible.maxX - size.width - margin)
        let top = min(statusItem.minY, visible.maxY) - gap
        return CGRect(x: x, y: max(top - size.height, visible.minY + margin), width: size.width, height: size.height)
    }

    /// Jendela samping (flyout atau Guide): di kanan `panel` bila muat, kalau tidak di kiri.
    /// `top`: batas atas yang diinginkan (koordinat layar); dijepit agar tetap di layar.
    static func sideFrame(size: CGSize, beside panel: CGRect, top: CGFloat, visible: CGRect) -> CGRect {
        var x = panel.maxX + gap
        if x + size.width > visible.maxX - margin {
            x = panel.minX - gap - size.width
        }
        let y = min(max(top - size.height, visible.minY + margin), visible.maxY - size.height - margin)
        return CGRect(x: x, y: y, width: size.width, height: size.height)
    }

    /// Posisi toast launch pertama: rata kanan dengan ikon.
    static func toastFrame(size: CGSize, statusItem: CGRect, visible: CGRect) -> CGRect {
        var x = statusItem.maxX - size.width
        x = min(max(x, visible.minX + margin), visible.maxX - size.width - margin)
        let top = min(statusItem.minY, visible.maxY) - gap
        return CGRect(x: x, y: top - size.height, width: size.width, height: size.height)
    }
}
