import AppKit

/// Jendela kaca tanpa garis title bar; isi SwiftUI menggambar latarnya sendiri.
enum ModernWindowStyle {
    static func apply(to window: NSWindow) {
        window.styleMask = [.titled, .closable, .fullSizeContentView]
        window.title = "RedactSnap"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isOpaque = false
        window.backgroundColor = .clear
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
    }
}
