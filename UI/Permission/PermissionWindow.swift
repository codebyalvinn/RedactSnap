import AppKit
import Combine
import SwiftUI

/// Jendela modal izin. Menutup jendela (tombol apa pun) melepas seluruh view-nya.
@MainActor
final class PermissionWindow: NSObject, NSWindowDelegate {
    private let onClose: () -> Void
    private let model: PermissionModel
    private var window: NSWindow?
    private var stepSubscription: AnyCancellable?

    init(model: PermissionModel? = nil, onClose: @escaping () -> Void) {
        self.model = model ?? PermissionModel(
            isGranted: { await PermissionGate.checkGrantedNow() },
            requestAccess: { PermissionGate.requestAccess() }
        )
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
            ModernWindowStyle.apply(to: window)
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
