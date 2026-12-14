/// Penyedia lisensi. Satu-satunya operasi jaringan di seluruh app.
protocol LicenseProvider {
    /// Melempar `LicenseError`.
    func activate(key: String, label: String) async throws -> LicenseActivation
}
