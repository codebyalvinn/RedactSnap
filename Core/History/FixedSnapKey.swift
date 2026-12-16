import CryptoKit

/// Untuk test dan pratinjau.
struct FixedSnapKey: SnapKeyProviding {
    let value: SymmetricKey?
    init(_ value: SymmetricKey? = SymmetricKey(size: .bits256)) { self.value = value }
    func key() -> SymmetricKey? { value }
}
