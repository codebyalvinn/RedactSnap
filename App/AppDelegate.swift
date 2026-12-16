import AppKit
import Carbon.HIToolbox
import os

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let logger = Logger(subsystem: "com.redactsnap.app", category: "app")
    private let appState = AppState()
    private let selectionOverlay = SelectionOverlayController()
    private var hotKeyManager: HotKeyManager?
    private var recallHotKey: HotKeyManager?
    private var recall: RecallController?
    private var editor: EditorController?
    private let toast = LaunchToastController()
    /// App yang aktif saat hotkey ditekan (sebelum overlay), untuk label kartu riwayat.
    private var sourceApp: String?
    private var statusItemController: StatusItemController?
    private var permissionWindow: PermissionWindow?
    private let warmUp = OCRWarmUp()
    private let signposter = OSSignposter(subsystem: "com.redactsnap.app", category: "performance")
    private let hud = HUDPresenter()
    private let licenseGate = LicenseGate(defaults: AppDefaults.store)
    private var licenseWindow: LicenseWindow?
    private let history = SnapHistory(store: DiskSnapStore(directory: DiskSnapStore.defaultDirectory(suffix: AppDefaults.suite),
                                                           keys: KeychainSnapKey()))
    /// Menandai redaksi terbaru, agar hasil lama yang telat tidak menimpa clipboard.
    private var generation = 0

    func applicationDidFinishLaunching(_ notification: Notification) {
        #if DEBUG
        // Mode tangkapan layar: hanya menampilkan satu jendela, tanpa hotkey atau menu.
        if UIPreview.showIfRequested() { return }
        #endif
        let hotKeyManager = HotKeyManager { [weak self] in
            self?.logger.notice("hotkey fired")
            self?.redactArea()
        }
        appState.isHotKeyAvailable = hotKeyManager.register()
        let recallKey = HotKeyManager(keyCode: kVK_ANSI_X, modifiers: optionKey | cmdKey, identifier: 2) { [weak self] in
            self?.logger.notice("recall hotkey fired")
            self?.toggleRecall()
        }
        appState.isRecallAvailable = recallKey.register()
        recallHotKey = recallKey
        if !appState.isHotKeyAvailable {
            logger.error("hotkey registration failed")
        }
        self.hotKeyManager = hotKeyManager
        warmUp.start()
        ShelfController.warmUpCapture()
        DragFileStore().cleanUp()
        history.start()

        statusItemController = StatusItemController(
            isHotKeyAvailable: appState.isHotKeyAvailable,
            isRecallAvailable: appState.isRecallAvailable,
            licenseGate: licenseGate,
            history: history,
            onRedactArea: { [weak self] in self?.redactArea() },
            onRecall: { [weak self] in self?.toggleRecall() },
            onGrantPermission: { [weak self] in self?.showPermissionWindow() },
            onEnterLicense: { [weak self] in self?.showLicenseWindow() }
        )
        recall = RecallController(history: history)
        let editor = EditorController(history: history)
        self.editor = editor
        hud.onEdit = { [weak self] in self?.editFromHUD() }
        recall?.onEdit = { [weak self] id in self?.editCommitted(id) }
        statusItemController?.onEdit = { [weak self] id in self?.editCommitted(id) }
        showLaunchToastIfNeeded()
    }

    /// Sekali saja: tunjukkan tempat app berada dan tawarkan Open at Login.
    private func showLaunchToastIfNeeded() {
        guard LaunchToastController.shouldShow() else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
            guard let self, let item = self.statusItemController else { return }
            self.toast.show(model: item.openAtLoginModel, statusItem: item.iconFrame)
        }
    }

    /// Quick-HUD → editor `live`: kepemilikan gambar asli pindah, lalu HUD tertutup.
    private func editFromHUD() {
        guard let editor, editor.acceptsNewDocument(), let handoff = hud.handOffToEditor() else { return }
        editor.open(live: handoff)
    }

    /// Shelf/Recall → editor `committed`: hanya hasil tersensor dari riwayat.
    private func editCommitted(_ id: UUID) {
        guard let editor, editor.acceptsNewDocument() else { return }
        statusItemController?.closePanel()
        recall?.dismiss(animated: false)
        editor.open(committed: id)
    }

    private func toggleRecall() {
        statusItemController?.closePanel()
        hud.dismiss(animated: false)
        recall?.toggle()
    }

    func applicationWillTerminate(_ notification: Notification) {
        DragFileStore().cleanUp()
        history.terminate()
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
        guard licenseGate.canRedact else {
            showLicenseWindow()
            return
        }
        guard !selectionOverlay.isActive else { return }
        statusItemController?.closePanel()
        recall?.dismiss(animated: false)
        toast.hide()
        let front = NSWorkspace.shared.frontmostApplication
        sourceApp = front?.bundleIdentifier == Bundle.main.bundleIdentifier ? nil : front?.localizedName
        hud.dismiss(animated: false)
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
            showStatus(.failed)
            return
        }
        hud.supersede()
        generation += 1
        let current = generation
        let area = selection.rect
        Task { await redact(request, from: area, generation: current) }
    }

    private func redact(_ request: CaptureRequest, from area: CGRect, generation current: Int) async {
        let started = Date()
        let interval = signposter.beginInterval("redaction")
        defer { signposter.endInterval("redaction", interval) }

        var captured: CGImage?
        do {
            // Capture dulu, selagi layar masih seperti saat diseleksi.
            let image = try await Task.detached(priority: .userInitiated) {
                try await ScreenCapturer.capture(request)
            }.value
            captured = image
            if !warmUp.isFinished {
                showStatus(.preparing)
                await warmUp.wait()
            }
            SnapSound.prepare()   // dekode saat OCR berjalan, supaya bunyi tanpa jeda
            let result = try await Task.detached(priority: .userInitiated) {
                try await RedactionPipeline.redact(image, scale: request.scale)
            }.value
            guard current == generation else { return }
            guard PasteboardWriter.write(result.payload) else {
                showStatus(.failed)
                return
            }
            licenseGate.recordSuccessfulRedaction()
            SnapSound.play()
            let milliseconds = Int(Date().timeIntervalSince(started) * 1000)
            logger.notice("redaction done: \(String(describing: result.outcome), privacy: .public), \(result.image.width, privacy: .public)x\(result.image.height, privacy: .public) px, \(milliseconds, privacy: .public) ms")
            let model = HUDModel(result: result, write: { PasteboardWriter.write($0) })
            let snapID = history.add(png: result.payload.png, redactedCount: result.redactedCount, sourceApp: sourceApp)
            model.historyEntryID = snapID
            model.sourceApp = sourceApp
            if let snapID {
                // Toggle di HUD ikut memperbarui gambar di Snap Clipboard.
                model.onCommit = { [weak history] payload, outcome in
                    history?.update(id: snapID, png: payload.png, redactedCount: outcome.redactedCount)
                }
            }
            hud.show(model, flyingFrom: area)
        } catch RedactionError.unreadable {
            guard current == generation else { return }
            logger.error("redaction failed: text unreadable")
            if let captured {
                let model = HUDModel(unreadable: captured, scale: request.scale)
                model.sourceApp = sourceApp
                hud.show(model)
            } else {
                showStatus(.unreadable)
            }
        } catch {
            guard current == generation else { return }
            logger.error("redaction failed: \(String(describing: type(of: error)), privacy: .public)")
            showStatus(.failed)
        }
    }

    private func showStatus(_ status: HUDStatus) {
        hud.show(HUDModel(status: status))
    }

    private func showLicenseWindow() {
        hud.dismiss(animated: false)
        if licenseWindow == nil {
            licenseWindow = LicenseWindow(gate: licenseGate) { [weak self] in
                self?.licenseWindow = nil
            }
        }
        licenseWindow?.show()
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
