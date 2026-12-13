import AppKit

/// Hasil seleksi area.
struct Selection {
    /// Koordinat global AppKit (origin kiri-bawah layar utama), satuan pt.
    let rect: CGRect
    /// Layar tempat drag dimulai.
    let screen: NSScreen
}
