import AppKit

/// Pemilik `NSTrackingArea` HUD, terpisah agar tidak bercampur dengan tracking milik SwiftUI.
final class HoverTracker: NSResponder {
    var onChange: ((Bool) -> Void)?

    override func mouseEntered(with event: NSEvent) {
        onChange?(true)
    }

    override func mouseExited(with event: NSEvent) {
        onChange?(false)
    }
}
