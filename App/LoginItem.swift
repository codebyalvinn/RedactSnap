import ServiceManagement

/// Open at Login lewat `SMAppService` (macOS 13+). Status dibaca ulang setiap kali ditampilkan,
/// karena user bisa mengubahnya di System Settings › General › Login Items.
protocol LoginItemControlling {
    var isEnabled: Bool { get }
    /// Melempar bila sistem menolak; pemanggil mengembalikan tampilan ke keadaan sebenarnya.
    func setEnabled(_ enabled: Bool) throws
}

struct SystemLoginItem: LoginItemControlling {
    var isEnabled: Bool { SMAppService.mainApp.status == .enabled }

    func setEnabled(_ enabled: Bool) throws {
        if enabled {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    }
}
