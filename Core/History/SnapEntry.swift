import Foundation

/// Metadata satu gambar di Snap Clipboard. Isi gambarnya hanya ada di disk (terenkripsi).
struct SnapEntry: Identifiable, Equatable, Sendable {
    let id: UUID
    let createdAt: Date
    var redactedCount: Int
}
