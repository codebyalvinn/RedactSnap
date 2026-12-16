import Foundation

/// Penyimpanan gambar Snap Clipboard.
protocol SnapStoring: Sendable {
    /// `payload` = `SnapPayload.encoded()`. Menimpa entri dengan `id` yang sama. `false` bila gagal (mis. kunci tidak tersedia).
    func save(_ entry: SnapEntry, payload: Data) -> Bool
    func list() -> [SnapEntry]
    func load(id: UUID) -> Data?
    func delete(id: UUID)
    func deleteAll()
}
