import AppKit
import os

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let logger = Logger(subsystem: "com.redactsnap.app", category: "app")
    private let appState = AppState()
    private let selectionOverlay = SelectionOverlayController()
    private var hotKeyManager: HotKeyManager?
    private var statusItemController: StatusItemController?
    private var permissionWindow: PermissionWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let hotKeyManager = HotKeyManager { [weak self] in
            self?.logger.notice("hotkey fired")
            self?.redactArea()
        }
        appState.isHotKeyAvailable = hotKeyManager.register()
        if !appState.isHotKeyAvailable {
            logger.error("hotkey registration failed")
        }
        self.hotKeyManager = hotKeyManager

        statusItemController = StatusItemController(
            isHotKeyAvailable: appState.isHotKeyAvailable,
            onRedactArea: { [weak self] in self?.redactArea() },
            onGrantPermission: { [weak self] in self?.showPermissionWindow() }
        )
    }

    /// Titik masuk tunggal untuk hotkey dan menu.
    private func redactArea() {
        guard PermissionGate.isGranted else {
            // Modal muncul sekali; setelah itu jalurnya lewat menu "Grant Screen Recording…".
            if permissionWindow != nil || !appState.hasShownPermissionPrompt {
                showPermissionWindow()
            } else {
                logger.notice("redact ignored: screen recording not granted")
            }
            return
        }
        guard !selectionOverlay.isActive else { return }
        logWindowCount("before overlay")
        selectionOverlay.begin { [weak self] selection in
            self?.handle(selection)
            // Ditunda satu putaran run loop agar jendela yang ditutup sudah dilepas.
            DispatchQueue.main.async { self?.logWindowCount("after overlay") }
        }
    }

    private func logWindowCount(_ moment: String) {
        #if DEBUG
        logger.notice("windows \(moment, privacy: .public): \(NSApp.windows.count, privacy: .public)")
        #endif
    }

    /// Capture dipasang di H2S1.
    private func handle(_ selection: Selection?) {
        guard let selection else {
            logger.notice("selection cancelled")
            return
        }
        let rect = selection.rect
        logger.notice("selection x=\(rect.minX, privacy: .public) y=\(rect.minY, privacy: .public) w=\(rect.width, privacy: .public) h=\(rect.height, privacy: .public)")
    }

    private func showPermissionWindow() {
        appState.hasShownPermissionPrompt = true
        if permissionWindow == nil {
            permissionWindow = PermissionWindow { [weak self] in
                self?.permissionWindow = nil
                self?.statusItemController?.setNeedsPermission(!PermissionGate.isGranted)
            }
        }
        permissionWindow?.show()
    }
}
