/// Open at Login lewat `SMAppService` (macOS 13+). Status dibaca ulang setiap kali ditampilkan,
/// karena user bisa mengubahnya di System Settings › General › Login Items.
protocol LoginItemControlling {
    var isEnabled: Bool { get }
    /// Melempar bila sistem menolak; pemanggil mengembalikan tampilan ke keadaan sebenarnya.
    func setEnabled(_ enabled: Bool) throws
}
