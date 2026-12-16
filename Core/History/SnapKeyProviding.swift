import CryptoKit

protocol SnapKeyProviding: Sendable {
    /// `nil` bila kunci tidak bisa dibaca atau dibuat; riwayat lalu tidak menyimpan apa pun.
    func key() -> SymmetricKey?
}
