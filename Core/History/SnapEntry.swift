import Foundation

/// Metadata satu gambar di Snap Clipboard. Isi gambarnya hanya ada di disk (terenkripsi).
struct SnapEntry: Identifiable, Equatable, Sendable {
    let id: UUID
    let createdAt: Date
    var redactedCount: Int
}

/// Metadata disimpan di nama file (`<uuid>.<epoch>.<jumlah>.snap`), bukan di isi file.
enum SnapFileName {
    static let fileExtension = "snap"

    static func make(_ entry: SnapEntry) -> String {
        "\(entry.id.uuidString).\(Int(entry.createdAt.timeIntervalSince1970)).\(entry.redactedCount).\(fileExtension)"
    }

    static func parse(_ name: String) -> SnapEntry? {
        let parts = name.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
        guard parts.count == 4, parts[3] == fileExtension,
              let id = UUID(uuidString: parts[0]),
              let epoch = TimeInterval(parts[1]), let count = Int(parts[2]), count >= 0 else { return nil }
        return SnapEntry(id: id, createdAt: Date(timeIntervalSince1970: epoch), redactedCount: count)
    }
}
