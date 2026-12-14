/// Apa yang terjadi pada gambar yang disalin.
enum RedactionOutcome: Equatable, Sendable {
    case redacted(count: Int)
    case nothingSensitive
}
