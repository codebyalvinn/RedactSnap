import CryptoKit
import Foundation
import Security

protocol SnapKeyProviding: Sendable {
    /// `nil` bila kunci tidak bisa dibaca atau dibuat; riwayat lalu tidak menyimpan apa pun.
    func key() -> SymmetricKey?
}

/// Kunci acak 256-bit di Keychain, terikat ke Mac ini. Hilang = gambar lama tak terbaca (dibuang).
final class KeychainSnapKey: SnapKeyProviding, @unchecked Sendable {
    private let service: String
    private let lock = NSLock()
    private var cached: SymmetricKey?

    init(service: String = "com.redactsnap.app.snap-clipboard") {
        self.service = service
    }

    func key() -> SymmetricKey? {
        lock.lock()
        defer { lock.unlock() }
        if let cached { return cached }
        if let data = read() {
            cached = SymmetricKey(data: data)
        } else {
            let fresh = SymmetricKey(size: .bits256)
            let data = fresh.withUnsafeBytes { Data($0) }
            if write(data) { cached = fresh }
        }
        return cached
    }

    private var baseQuery: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: service,
         kSecAttrAccount as String: "key"]
    }

    private func read() -> Data? {
        var query = baseQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess else { return nil }
        return result as? Data
    }

    private func write(_ data: Data) -> Bool {
        var query = baseQuery
        query[kSecValueData as String] = data
        query[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        return SecItemAdd(query as CFDictionary, nil) == errSecSuccess
    }
}

/// Untuk test dan pratinjau.
struct FixedSnapKey: SnapKeyProviding {
    let value: SymmetricKey?
    init(_ value: SymmetricKey? = SymmetricKey(size: .bits256)) { self.value = value }
    func key() -> SymmetricKey? { value }
}
