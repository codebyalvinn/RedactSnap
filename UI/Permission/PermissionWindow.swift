import AppKit
import Combine
import SwiftUI

/// Jendela modal izin. Menutup jendela (tombol apa pun) melepas seluruh view-nya.
@MainActor
final class PermissionWindow: NSObject, NSWindowDelegate {
    private let onClose: () -> Void
    private let model = PermissionModel(
        isGranted: { await PermissionGate.checkGrantedNow() },
        requestAccess: { PermissionGate.requestAccess() }
    )
    private var window: NSWindow?
    private var stepSubscription: AnyCancellable?

    init(onClose: @escaping () -> Void) {
        self.onClose = onClose
        super.init()
    }

    func show() {
        if window == nil {
            let view = PermissionView(
                model: model,
                onNotNow: { [weak self] in self?.window?.close() },
                onRestart: { PermissionGate.relaunch() }
            )
            let hosting = NSHostingController(rootView: view)
            let window = NSWindow(contentViewController: hosting)
            window.styleMask = [.titled, .closable]
            window.title = "RedactSnap"
            window.isReleasedWhenClosed = false
            window.delegate = self
            // Ukuran SwiftUI harus diterapkan dulu, kalau tidak `center()` meleset.
            window.setContentSize(hosting.view.fittingSize)
            window.center()
            self.window = window

            // Setelah izin diberikan, pengguna masih di System Settings: angkat jendela ini.
            stepSubscription = model.$step
                .filter { $0 == .restart }
                .sink { [weak self] _ in self?.bringToFront() }
        }
        bringToFront()
    }

    func windowWillClose(_ notification: Notification) {
        model.stopPolling()
        stepSubscription = nil
        window?.contentViewController = nil
        window = nil
        onClose()
    }

    private func bringToFront() {
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}
