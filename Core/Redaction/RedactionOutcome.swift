/// Apa yang terjadi pada gambar yang disalin.
enum RedactionOutcome: Equatable, Sendable {
    case redacted(count: Int)
    case nothingSensitive
    /// OCR gagal atau timeout: gambar asli disalin apa adanya (BLUEPRINT §5).
    case unreadable
}
