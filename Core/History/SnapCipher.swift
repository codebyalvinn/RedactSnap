import CryptoKit
import Foundation

/// AES-256-GCM (CryptoKit bawaan Apple). Format: nonce + ciphertext + tag.
enum SnapCipher {
    static func seal(_ data: Data, key: SymmetricKey) -> Data? {
        try? AES.GCM.seal(data, using: key).combined
    }

    static func open(_ data: Data, key: SymmetricKey) -> Data? {
        guard let box = try? AES.GCM.SealedBox(combined: data) else { return nil }
        return try? AES.GCM.open(box, using: key)
    }
}
