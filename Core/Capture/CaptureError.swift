/// Kegagalan capture; tidak membawa isi layar.
enum CaptureError: Error {
    case displayNotFound
    case noFrame
}
