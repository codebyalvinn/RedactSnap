/// State global aplikasi.
@MainActor
final class AppState {
    /// `false` bila registrasi `⌘⇧X` gagal; menu menampilkan "⌘⇧X unavailable".
    var isHotKeyAvailable = false
    /// `false` bila registrasi `⌥⌘X` (Recall HUD) gagal.
    var isRecallAvailable = false
    /// Modal izin hanya muncul otomatis sekali per peluncuran (tidak disimpan,
    /// supaya `tccutil reset` memunculkannya lagi).
    var hasShownPermissionPrompt = false
}
