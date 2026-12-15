import CoreGraphics

/// Tahapan drag-out dari pratinjau.
enum DragPhase {
    case began
    /// Posisi kursor dalam koordinat layar.
    case moved(CGPoint)
    /// `success`: tujuan menerima gambar.
    case ended(success: Bool)
}
