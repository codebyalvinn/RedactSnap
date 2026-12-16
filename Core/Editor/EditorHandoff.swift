import CoreGraphics
import Foundation

/// Serah terima mode `live`: kepemilikan gambar asli + kotak OCR pindah dari HUD ke editor.
/// Hanya ada satu pemilik; HUD tidak menyimpan salinan.
struct EditorHandoff: Sendable {
    let original: CGImage
    let regions: [DetectedRegion]
    let scale: CGFloat
    let historyEntryID: UUID?
    /// OCR gagal: belum ada yang disalin, dan editor mewajibkan minimal satu sensor manual (EDITOR-SPEC §2.3).
    var isTextUnreadable = false
    /// App asal tangkapan, untuk entri riwayat yang baru dibuat oleh editor.
    var sourceApp: String?
}
