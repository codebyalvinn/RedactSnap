import AppKit
import SwiftUI

/// Panel mengambang yang tidak mencuri fokus. `dismiss()` melepas seluruh buffer gambar.
final class QuickHUDPanel: NSPanel {
    private static let margin: CGFloat = 20

    init() {
        super.init(
            contentRect: .zero,
            styleMask: [.nonactivatingPanel, .borderless, .fullSizeContentView],
            backing: .buffered,
            defer: true
        )
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        backgroundColor = .clear
        isOpaque = false
        hasShadow = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
    }

    /// Pojok kanan bawah layar yang memuat kursor.
    func show(status: HUDStatus, image: CGImage?, onClose: @escaping () -> Void) {
        let hosting = FirstMouseHostingView(rootView: HUDContentView(status: status, image: image, onClose: onClose))
        contentView = hosting
        let size = hosting.fittingSize
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { $0.frame.contains(mouse) } ?? NSScreen.main
        guard let area = screen?.visibleFrame else { return }
        setFrame(
            NSRect(x: area.maxX - size.width - Self.margin, y: area.minY + Self.margin,
                   width: size.width, height: size.height),
            display: true
        )
        orderFrontRegardless()
    }

    func dismiss() {
        orderOut(nil)
        contentView = nil
        close()
    }
}
