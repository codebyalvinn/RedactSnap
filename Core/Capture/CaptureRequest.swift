import AppKit

/// Parameter capture yang aman dikirim ke background (`NSScreen` tidak `Sendable`).
struct CaptureRequest: Sendable {
    let displayID: CGDirectDisplayID
    /// Lokal display, origin kiri-atas, pt.
    let sourceRect: CGRect
    let pixelWidth: Int
    let pixelHeight: Int
    let scale: CGFloat

    /// `nil` bila layar tidak punya ID display.
    @MainActor
    init?(selection: Selection) {
        let key = NSDeviceDescriptionKey("NSScreenNumber")
        guard let number = selection.screen.deviceDescription[key] as? NSNumber else { return nil }
        displayID = number.uint32Value
        scale = selection.screen.backingScaleFactor
        sourceRect = CaptureGeometry.sourceRect(for: selection.rect, screenFrame: selection.screen.frame, scale: scale)
        (pixelWidth, pixelHeight) = CaptureGeometry.pixelSize(of: sourceRect, scale: scale)
    }
}
