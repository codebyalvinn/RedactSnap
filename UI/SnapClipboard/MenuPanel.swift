import AppKit

/// Panel gaya menu: tidak mengaktifkan app, tapi bisa menerima papan ketik (⌘Z, Esc).
final class MenuPanel: NSPanel {
    var onCancel: (() -> Void)?
    /// Menerima papan ketik (panah, ↩, ⌫, ⌘Z…). `true` = sudah ditangani.
    var onKey: ((NSEvent) -> Bool)?

    /// Sudut jendela. SwiftUI (terutama dengan NSScrollView) tidak selalu memotong sudutnya sendiri.
    var cornerRadius: CGFloat = MenuPanelBackground.cornerRadius

    override var contentView: NSView? {
        didSet {
            guard let view = contentView else { return }
            view.wantsLayer = true
            view.layer?.cornerRadius = cornerRadius
            view.layer?.cornerCurve = .continuous
            view.layer?.masksToBounds = true
        }
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    init() {
        super.init(
            contentRect: .zero,
            styleMask: [.nonactivatingPanel, .borderless, .fullSizeContentView],
            backing: .buffered,
            defer: true
        )
        level = .popUpMenu
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        backgroundColor = .clear
        isOpaque = false
        hasShadow = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        animationBehavior = .none
    }

    override func cancelOperation(_ sender: Any?) {
        onCancel?()
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 {
            onCancel?()
        } else if onKey?(event) != true {
            super.keyDown(with: event)
        }
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if event.modifierFlags.contains(.command), onKey?(event) == true { return true }
        return super.performKeyEquivalent(with: event)
    }
}
