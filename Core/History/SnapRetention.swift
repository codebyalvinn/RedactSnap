import Foundation

/// Kapan gambar di Snap Clipboard dihapus otomatis.
enum SnapRetention: String, CaseIterable, Identifiable, Sendable {
    case off, fiveMinutes, fifteenMinutes, thirtyMinutes, oneHour, onQuit

    static let `default`: SnapRetention = .oneHour
    static let defaultsKey = "snapRetention"
    static let changedAtKey = "snapRetentionChangedAt"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .off: return "Don't keep"
        case .fiveMinutes: return "After 5 minutes"
        case .fifteenMinutes: return "After 15 minutes"
        case .thirtyMinutes: return "After 30 minutes"
        case .oneHour: return "After 1 hour"
        case .onQuit: return "When RedactSnap quits"
        }
    }

    /// Umur maksimum. `nil` = tanpa batas waktu (lihat `.onQuit`); `.off` = 0.
    var lifetime: TimeInterval? {
        switch self {
        case .off: return 0
        case .fiveMinutes: return 300
        case .fifteenMinutes: return 900
        case .thirtyMinutes: return 1800
        case .oneHour: return 3600
        case .onQuit: return nil
        }
    }
}

extension SnapRetention {
    /// Label ringkas untuk tombol pilihan.
    var shortTitle: String {
        switch self {
        case .off: return "Off"
        case .fiveMinutes: return "5 min"
        case .fifteenMinutes: return "15 min"
        case .thirtyMinutes: return "30 min"
        case .oneHour: return "1 hour"
        case .onQuit: return "On quit"
        }
    }
}
