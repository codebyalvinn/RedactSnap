/// Status yang ditampilkan di header Quick-HUD.
enum HUDStatus: Equatable {
    /// Model OCR masih dimuat (biasanya hanya pemakaian pertama).
    case preparing
    case done(RedactionOutcome)
    /// Capture atau render gagal; clipboard tidak diubah.
    case failed

    var title: String {
        switch self {
        case .preparing: return "Getting ready, one moment…"
        case .done(.redacted(let count)): return "\(count) redacted · Copied ✓"
        case .done(.nothingSensitive): return "No sensitive data detected · Copied ✓"
        case .done(.unreadable): return "Couldn't read text, nothing blurred"
        case .failed: return "Something went wrong. Nothing was copied."
        }
    }

    /// Butuh perhatian: gambar di clipboard (bila ada) tidak disensor.
    var isWarning: Bool {
        self == .done(.unreadable) || self == .failed
    }
}
