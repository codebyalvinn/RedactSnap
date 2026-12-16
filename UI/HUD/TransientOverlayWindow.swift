import AppKit

/// Jendela tembus pandang sekali pakai untuk animasi di atas layar; tidak menerima mouse.
final class TransientOverlayWindow: NSWindow {
    let canvas = CALayer()

    /// `frame` dalam koordinat layar; layer `canvas` memakai koordinat relatif terhadapnya.
    init(frame: CGRect) {
        super.init(contentRect: frame, styleMask: .borderless, backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        ignoresMouseEvents = true
        isReleasedWhenClosed = false
        animationBehavior = .none
        level = NSWindow.Level(rawValue: NSWindow.Level.floating.rawValue + 1)
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        let view = NSView(frame: CGRect(origin: .zero, size: frame.size))
        view.layer = canvas
        view.wantsLayer = true
        contentView = view
    }

    /// Tanpa ini AppKit mendorong jendela ke bawah menu bar; potret Genie jadi bergeser (±14 pt)
    /// dari jendela aslinya dan terlihat sebagai dua lapis yang bertumpuk.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }

    /// Lepas seluruh isi (dan buffer gambarnya).
    func discard() {
        canvas.sublayers?.forEach { $0.removeFromSuperlayer() }
        orderOut(nil)
        contentView = nil
        close()
    }
}
