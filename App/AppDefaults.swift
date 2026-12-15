import Foundation

/// Penyimpanan trial dan lisensi. Di Debug, `RS_DEFAULTS_SUITE` memisahkan instance uji
/// dari data asli pengguna di Mac yang sama.
enum AppDefaults {
    /// Nama suite uji (hanya Debug); dipakai juga untuk memisahkan folder Snap Clipboard.
    static var suite: String? {
        #if DEBUG
        return ProcessInfo.processInfo.environment["RS_DEFAULTS_SUITE"]
        #else
        return nil
        #endif
    }

    static var store: UserDefaults {
        #if DEBUG
        if let suite = ProcessInfo.processInfo.environment["RS_DEFAULTS_SUITE"],
           let defaults = UserDefaults(suiteName: suite) {
            return defaults
        }
        #endif
        return .standard
    }
}
