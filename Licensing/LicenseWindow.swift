import AppKit
import SwiftUI

/// Jendela kecil "Enter License Key". Dilepas seluruhnya saat ditutup.
@MainActor
final class LicenseWindow: NSObject, NSWindowDelegate {
    private let window = NSWindow(
        contentRect: .zero, styleMask: [.titled, .closable], backing: .buffered, defer: true
    )
    private let onClose: () -> Void

    init(gate: LicenseGate, onClose: @escaping () -> Void) {
        self.onClose = onClose
        super.init()
        let view = LicenseView(
            model: LicenseModel(gate: gate),
            onBuy: { NSWorkspace.shared.open($0) },
            onDone: { [weak self] in self?.window.close() }
        )
        let hosting = NSHostingView(rootView: view)
        window.title = "RedactSnap"
        window.contentView = hosting
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.setContentSize(hosting.fittingSize)
        window.center()
    }

    func show() {
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        window.contentView = nil
        onClose()
    }
}
