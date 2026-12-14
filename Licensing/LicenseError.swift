/// Kegagalan aktivasi, dengan pesan yang ditampilkan ke pengguna.
enum LicenseError: Error, Equatable {
    case unknownKey
    case refused
    case invalidKey
    case offline
    case server
    case notConfigured

    var message: String {
        switch self {
        case .unknownKey: return "That license key wasn’t recognized. Check it and try again."
        case .refused: return "This key can’t be activated. It may be revoked or already in use on the maximum number of Macs."
        case .invalidKey: return "That doesn’t look like a valid license key."
        case .offline: return "Check your connection and try again."
        case .server: return "The license server didn’t respond as expected. Please try again later."
        case .notConfigured: return "Licensing isn’t set up in this build."
        }
    }
}
