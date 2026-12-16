import Foundation

/// Penyimpanan trial, lisensi, dan preferensi. Di Debug, instance uji dan unit test dipisahkan
/// dari data asli pengguna di Mac yang sama.
enum AppDefaults {
    /// Nama suite uji (hanya Debug); dipakai juga untuk memisahkan folder Snap Clipboard.
    static var suite: String? {
        #if DEBUG
        let environment = ProcessInfo.processInfo.environment
        if let name = environment["RS_DEFAULTS_SUITE"] { return name }
        // Unit test berjalan di dalam app: tanpa ini test menulis ke preferensi dan riwayat asli pengguna.
        return environment["XCTestConfigurationFilePath"] == nil ? nil : "RedactSnapTests"
        #else
        return nil
        #endif
    }

    static var store: UserDefaults {
        suite.flatMap { UserDefaults(suiteName: $0) } ?? .standard
    }
}
