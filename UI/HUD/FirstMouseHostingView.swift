import AppKit
import SwiftUI

/// Panel tidak pernah aktif: klik pertama harus langsung sampai, dan hover harus terlacak
/// walau app tidak aktif.
final class FirstMouseHostingView<Content: View>: NSHostingView<Content> {
    let hoverTracker = HoverTracker()
    private var hoverArea: NSTrackingArea?

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let hoverArea {
            removeTrackingArea(hoverArea)
        }
        var options: NSTrackingArea.Options = [.activeAlways, .inVisibleRect, .mouseEnteredAndExited]
        // HUD bisa muncul tepat di bawah kursor: anggap sudah di dalam agar `exit` tetap terkirim.
        if let window, window.frame.contains(NSEvent.mouseLocation) {
            options.insert(.assumeInside)
        }
        let area = NSTrackingArea(rect: .zero, options: options, owner: hoverTracker)
        addTrackingArea(area)
        hoverArea = area
    }
}
