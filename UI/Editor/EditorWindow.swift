import AppKit

/// Jendela editor. Meneruskan tombol ke controller; yang tidak ditangani jatuh ke responder biasa.
final class EditorWindow: NSWindow {
    /// Mengembalikan `true` bila tombol sudah ditangani.
    var onKey: ((NSEvent) -> Bool)?
    var onCommandKey: ((NSEvent) -> Bool)?

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        // Saat mengetik di text field, biarkan menu Edit (⌘Z/⌘C/⌘V/⌘A) yang bekerja.
        if firstResponder is NSText { return super.performKeyEquivalent(with: event) }
        if event.modifierFlags.contains(.command), onCommandKey?(event) == true { return true }
        return super.performKeyEquivalent(with: event)
    }

    override func keyDown(with event: NSEvent) {
        if firstResponder is NSText { super.keyDown(with: event); return }
        if onKey?(event) == true { return }
        super.keyDown(with: event)
    }
}
