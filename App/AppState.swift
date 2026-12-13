/// State global aplikasi.
@MainActor
final class AppState {
    /// `false` bila registrasi `⌘⇧X` gagal; menu menampilkan "⌘⇧X unavailable".
    var isHotKeyAvailable = false
}
