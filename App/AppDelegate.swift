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
    private let warmUp = OCRWarmUp()
    private let signposter = OSSignposter(subsystem: "com.redactsnap.app", category: "performance")
    private var hud: QuickHUDPanel?
    /// Menandai redaksi terbaru, agar hasil lama yang telat tidak menimpa clipboard.
    private var generation = 0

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
        warmUp.start()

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
        dismissHUD()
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

    private func handle(_ selection: Selection?) {
        guard let selection else {
            logger.notice("selection cancelled")
            return
        }
        guard let request = CaptureRequest(selection: selection) else {
            logger.error("capture failed: unknown display")
            showHUD(.failed, image: nil)
            return
        }
        generation += 1
        let current = generation
        Task { await redact(request, generation: current) }
    }

    private func redact(_ request: CaptureRequest, generation current: Int) async {
        let started = Date()
        let interval = signposter.beginInterval("redaction")
        defer { signposter.endInterval("redaction", interval) }

        do {
            // Capture dulu, selagi layar masih seperti saat diseleksi.
            let image = try await Task.detached(priority: .userInitiated) {
                try await ScreenCapturer.capture(request)
            }.value
            if !warmUp.isFinished {
                showHUD(.preparing, image: nil)
                await warmUp.wait()
            }
            let result = try await Task.detached(priority: .userInitiated) {
                try await RedactionPipeline.redact(image, scale: request.scale)
            }.value
            guard current == generation else { return }
            guard PasteboardWriter.write(result.payload) else {
                showHUD(.failed, image: nil)
                return
            }
            let milliseconds = Int(Date().timeIntervalSince(started) * 1000)
            logger.notice("redaction done: \(String(describing: result.outcome), privacy: .public), \(result.image.width, privacy: .public)x\(result.image.height, privacy: .public) px, \(milliseconds, privacy: .public) ms")
            showHUD(.done(result.outcome), image: result.image)
        } catch RedactionError.unreadable {
            guard current == generation else { return }
            logger.error("redaction failed: text unreadable")
            showHUD(.unreadable, image: nil)
        } catch {
            guard current == generation else { return }
            logger.error("redaction failed: \(String(describing: type(of: error)), privacy: .public)")
            showHUD(.failed, image: nil)
        }
    }

    private func showHUD(_ status: HUDStatus, image: CGImage?) {
        let panel = hud ?? QuickHUDPanel()
        hud = panel
        panel.show(status: status, image: image) { [weak self] in self?.dismissHUD() }
    }

    private func dismissHUD() {
        guard let panel = hud else { return }
        panel.dismiss()
        hud = nil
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
