import Foundation

/// Bukti aktivasi di Mac ini. Hanya ID aktivasi yang disimpan: key tidak dibutuhkan lagi
/// karena tidak ada re-validasi, dan data pelanggan dari server tidak pernah disimpan.
struct LicenseStore {
    private static let key = "licenseActivationID"

    let defaults: UserDefaults

    var isLicensed: Bool { !(defaults.string(forKey: Self.key) ?? "").isEmpty }

    func save(_ activation: LicenseActivation) {
        defaults.set(activation.id, forKey: Self.key)
    }
}
