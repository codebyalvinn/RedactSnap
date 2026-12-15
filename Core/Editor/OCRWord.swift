import CoreGraphics

/// Satu kata hasil OCR untuk fitur salin teks. Hanya ada di memori selama editor terbuka;
/// tidak pernah di-log, ditulis ke disk, atau masuk riwayat.
struct OCRWord: Equatable, Sendable {
    let text: String
    /// Piksel gambar yang di-OCR (hasil tersensor + crop), origin kiri-atas.
    let rect: CGRect
    /// Indeks baris pada hasil Vision (urutan baca).
    let line: Int
}
