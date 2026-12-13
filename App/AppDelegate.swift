import AppKit
import os

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let logger = Logger(subsystem: "com.redactsnap.app", category: "app")
    private let appState = AppState()
    private var hotKeyManager: HotKeyManager?
    private var statusItemController: StatusItemController?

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
            onRedactArea: { [weak self] in self?.redactArea() }
        )
    }

    /// Titik masuk tunggal untuk hotkey dan menu. Seleksi area dipasang di H1S2.
    private func redactArea() {
        logger.notice("redact area requested")
    }
}
