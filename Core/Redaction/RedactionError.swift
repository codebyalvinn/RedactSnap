/// Kegagalan setelah capture. Saat terjadi, tidak ada yang disalin ke clipboard.
enum RedactionError: Error {
    case renderFailed
    case encodingFailed
}
