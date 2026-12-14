import Foundation

/// Satu-satunya tempat yang memutuskan boleh tidaknya redaksi: lisensi atau sisa trial.
struct LicenseGate {
    let trial: TrialCounter
    let store: LicenseStore

    init(defaults: UserDefaults = .standard) {
        trial = TrialCounter(defaults: defaults)
        store = LicenseStore(defaults: defaults)
    }

    var isLicensed: Bool { store.isLicensed }
    var canRedact: Bool { isLicensed || trial.remaining > 0 }

    /// Dipanggil setelah gambar benar-benar sampai di clipboard, bukan saat batal atau gagal.
    func recordSuccessfulRedaction() {
        guard !isLicensed else { return }
        trial.consume()
    }

    var menuTitle: String {
        isLicensed ? "Licensed ✓" : "Trial: \(trial.remaining) of \(TrialCounter.limit) left"
    }
}
