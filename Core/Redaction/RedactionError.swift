/// Kegagalan setelah capture. Saat terjadi, tidak ada yang disalin ke clipboard.
enum RedactionError: Error {
    /// OCR gagal atau timeout: tanpa hasil OCR tidak ada yang bisa dijamin aman.
    case unreadable
    case renderFailed
    case encodingFailed
}
