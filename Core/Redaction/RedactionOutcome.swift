/// Apa yang terjadi pada gambar yang disalin.
enum RedactionOutcome: Equatable, Sendable {
    case redacted(count: Int)
    case nothingSensitive
}

extension RedactionOutcome {
    var redactedCount: Int {
        if case .redacted(let count) = self { return count }
        return 0
    }
}
