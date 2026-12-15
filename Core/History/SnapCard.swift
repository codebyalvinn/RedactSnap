import CoreGraphics

/// Isi tampilan satu kartu riwayat. Hanya hidup selama shelf/Recall HUD terbuka.
struct SnapCard {
    let thumbnail: CGImage
    let sourceApp: String?
    let pixelSize: CGSize
}
