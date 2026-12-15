import AppKit

/// Title bar menyatu dengan isi jendela.
enum ModernWindowStyle {
    static func apply(to window: NSWindow) {
        window.styleMask = [.titled, .closable]
        window.title = "RedactSnap"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
    }
}
