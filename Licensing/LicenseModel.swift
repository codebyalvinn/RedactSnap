import Combine
import Foundation
import SystemConfiguration

/// State jendela lisensi. Jaringan hanya dipakai saat `activate()` dipanggil.
@MainActor
final class LicenseModel: ObservableObject {
    @Published var key = ""
    @Published private(set) var isActivating = false
    @Published private(set) var isActivated: Bool
    @Published private(set) var errorMessage: String?

    let checkoutURL: URL?
    private let gate: LicenseGate
    private let provider: LicenseProvider?
    private let deviceName: () -> String

    init(
        gate: LicenseGate,
        provider: LicenseProvider? = LicenseConfiguration.current.map { PolarLicenseProvider(configuration: $0) },
        checkoutURL: URL? = LicenseConfiguration.current?.checkoutURL,
        deviceName: @escaping () -> String = LicenseModel.computerName
    ) {
        self.gate = gate
        self.provider = provider
        self.checkoutURL = checkoutURL
        self.deviceName = deviceName
        isActivated = gate.isLicensed
    }

    var trialLine: String {
        gate.trial.remaining == 0
            ? "Your \(TrialCounter.limit) free redactions are used up."
            : "\(gate.trial.remaining) of \(TrialCounter.limit) free redactions left."
    }

    var canActivate: Bool { !trimmedKey.isEmpty && !isActivating }

    private var trimmedKey: String { key.trimmingCharacters(in: .whitespacesAndNewlines) }

    func activate() async {
        guard canActivate else { return }
        guard let provider else {
            errorMessage = LicenseError.notConfigured.message
            return
        }
        isActivating = true
        errorMessage = nil
        defer { isActivating = false }
        do {
            let activation = try await provider.activate(key: trimmedKey, label: deviceName())
            gate.store.save(activation)
            isActivated = true
        } catch {
            errorMessage = (error as? LicenseError ?? .server).message
        }
    }

    /// Nama Mac dari System Settings, dibaca lokal (`Host` bisa memicu lookup jaringan).
    nonisolated static func computerName() -> String {
        #if DEBUG
        // Uji aktivasi tanpa mengirim nama Mac asli.
        if let label = ProcessInfo.processInfo.environment["RS_LICENSE_LABEL"] { return label }
        #endif
        return (SCDynamicStoreCopyComputerName(nil, nil) as String?) ?? "Mac"
    }
}
