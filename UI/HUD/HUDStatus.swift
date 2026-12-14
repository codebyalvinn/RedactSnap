/// Status yang ditampilkan di header Quick-HUD.
enum HUDStatus: Equatable {
    /// Model OCR masih dimuat (biasanya hanya pemakaian pertama).
    case preparing
    case done(RedactionOutcome)
    /// Teks tidak bisa dibaca; clipboard tidak diubah.
    case unreadable
    /// Capture atau render gagal; clipboard tidak diubah.
    case failed

    var title: String {
        switch self {
        case .preparing: return "Getting ready, one moment…"
        case .done(.redacted(let count)): return "\(count) redacted · Copied ✓"
        case .done(.nothingSensitive): return "No sensitive data detected · Copied ✓"
        case .unreadable: return "Couldn't read text. Nothing was copied."
        case .failed: return "Something went wrong. Nothing was copied."
        }
    }

    /// Butuh perhatian: tidak ada yang disalin.
    var isWarning: Bool {
        self == .unreadable || self == .failed
    }
}
