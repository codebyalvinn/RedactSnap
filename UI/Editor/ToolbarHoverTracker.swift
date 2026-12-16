import SwiftUI

/// Hover lewat `NSTrackingArea` (aktif walau jendela belum key). `onHover` bawaan SwiftUI tidak andal
/// di area toolbar yang menyatu dengan title bar.
private struct ToolbarHoverTracker: NSViewRepresentable {
    let handler: (Bool) -> Void

    final class TrackingView: NSView {
        var handler: ((Bool) -> Void)?
        override func updateTrackingAreas() {
            super.updateTrackingAreas()
            trackingAreas.forEach(removeTrackingArea)
            addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                                           owner: self, userInfo: nil))
        }
        override func mouseEntered(with event: NSEvent) { handler?(true) }
        override func mouseExited(with event: NSEvent) { handler?(false) }
        override func hitTest(_ point: NSPoint) -> NSView? { nil }   // tidak menelan klik
    }

    func makeNSView(context: Context) -> TrackingView {
        let view = TrackingView()
        view.handler = handler
        return view
    }

    func updateNSView(_ view: TrackingView, context: Context) { view.handler = handler }
}

extension View {
    func trackToolbarHover(_ handler: @escaping (Bool) -> Void) -> some View {
        background(ToolbarHoverTracker(handler: handler))
    }
}
