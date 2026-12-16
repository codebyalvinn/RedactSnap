#if DEBUG
import AppKit
import ImageIO

/// Menampilkan satu jendela dalam keadaan tertentu untuk tangkapan layar. Tidak menyentuh
/// izin, lisensi, atau jaringan yang sebenarnya. `RS_APPEARANCE=light|dark`, `RS_PREVIEW=…`.
@MainActor
enum UIPreview {
    private static var window: AnyObject?
    private static var recallPreview: RecallController?
    private static var editorPreview: EditorController?
    private static let hudPreview = HUDPresenter()
    private static let toastPreview = LaunchToastController()

    private final class PreviewLoginItem: LoginItemControlling {
        var isEnabled = false
        func setEnabled(_ enabled: Bool) throws { isEnabled = enabled }
    }

    private struct RejectingProvider: LicenseProvider {
        func activate(key: String, label: String) async throws -> LicenseActivation {
            throw LicenseError.unknownKey
        }
    }

    static func showIfRequested() -> Bool {
        let environment = ProcessInfo.processInfo.environment
        if let appearance = environment["RS_APPEARANCE"] {
            NSApp.appearance = NSAppearance(named: appearance == "dark" ? .darkAqua : .aqua)
        }
        guard let name = environment["RS_PREVIEW"] else { return false }
        if name.hasPrefix("editor") {
            showEditor(name)
        } else if name.hasPrefix("hud") {
            showHUD(name)
        } else if name == "toast" || name == "menu-trial" || name.hasPrefix("shelf") || name == "recall" {
            showTrialMenu()
        } else if name.hasPrefix("permission") {
            showPermission(name)
        } else {
            showLicense(name)
        }
        return true
    }

    private static func showTrialMenu() {
        guard let defaults = previewDefaults() else { return }
        defaults.set(6, forKey: "trialRedactionsUsed")
        let history = SnapHistory(store: InMemorySnapStore(), defaults: defaults)
        history.start()
        let controller = StatusItemController(isHotKeyAvailable: true, isRecallAvailable: true,
                                              licenseGate: LicenseGate(defaults: defaults),
                                              history: history, loginItem: PreviewLoginItem(),
                                              onRedactArea: {}, onRecall: {}, onGrantPermission: {},
                                              onEnterLicense: {})
        window = controller
        let name = ProcessInfo.processInfo.environment["RS_PREVIEW"] ?? ""
        if environmentHasSamples && name != "shelf-empty" { Self.fill(history) }
        if name == "toast" {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                toastPreview.show(model: controller.openAtLoginModel, statusItem: controller.iconFrame, defaults: defaults)
            }
            return
        }
        if name == "recall" {
            recallPreview = RecallController(history: history)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { recallPreview?.show() }
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            controller.showShelfForPreview()
            guard name == "shelf-menu" || name == "shelf-guide" else { return }
            // Setelah shelf selesai terbuka; sebelum itu jendelanya masih diparkir di tepi bawah layar.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                controller.openFlyoutForPreview(withGuide: name == "shelf-guide")
            }
        }
    }

    /// `hud`, `hud-expanded`, `hud-clean`, `hud-unreadable`, `hud-preparing`.
    private static func showHUD(_ name: String) {
        guard let image = UIPreviewSample.textImage() else { return }
        let model: HUDModel
        switch name {
        case "hud-unreadable": model = HUDModel(unreadable: image, scale: 2)
        case "hud-preparing": model = HUDModel(status: .preparing)
        default:
            let regions = name == "hud-clean" ? [] : UIPreviewSample.regions
            guard let result = try? RedactionPipeline.compose(image, regions: regions, scale: 2) else { return }
            model = HUDModel(result: result, write: { _ in true })
            model.isExpanded = name == "hud-expanded"
        }
        hudPreview.show(model)
    }

    /// `editor-live` (kotak OCR contoh + gambar asli sintetis) dan `editor-committed` (dari riwayat contoh).
    private static func showEditor(_ name: String) {
        guard let defaults = previewDefaults() else { return }
        let history = SnapHistory(store: InMemorySnapStore(), defaults: defaults)
        history.start()
        let controller = EditorController(history: history)
        editorPreview = controller
        if name == "editor-live" || name == "editor-unreadable" {
            guard let image = UIPreviewSample.textImage() else { return }
            let unreadable = name == "editor-unreadable"
            controller.open(live: EditorHandoff(original: image, regions: unreadable ? [] : UIPreviewSample.regions, scale: 2,
                                                historyEntryID: nil, isTextUnreadable: unreadable))
            if ProcessInfo.processInfo.environment["RS_PREVIEW_ANNOTATE"] != nil { controller.seedForPreview() }
            if let key = ProcessInfo.processInfo.environment["RS_PREVIEW_KEY"] { controller.pressForPreview(key) }
        } else if let png = samplePNG(seed: 1), let id = history.add(png: png, redactedCount: 2, sourceApp: "Notes") {
            controller.open(committed: id)
        }
    }

    private static var environmentHasSamples: Bool {
        ProcessInfo.processInfo.environment["RS_PREVIEW_EMPTY"] == nil
    }

    /// Gambar contoh sintetis (bukan tangkapan layar asli) untuk pratinjau panel.
    private static func fill(_ history: SnapHistory) {
        let apps = ["Slack", "Safari", "Terminal", "Mail", "Notes"]
        for (index, count) in [3, 1, 0, 2, 4].enumerated() {
            // Kartu ke-2 dari kiri sangat lebar (seperti tangkapan baris menu/terminal): menguji hit-test gambar yang meluap.
            guard let png = samplePNG(seed: count, size: index == 3 ? CGSize(width: 1400, height: 260) : CGSize(width: 320, height: 200)) else { continue }
            history.add(png: png, redactedCount: count, sourceApp: apps[index])
        }
    }

    private static func samplePNG(seed: Int, size: CGSize = CGSize(width: 320, height: 200)) -> Data? {
        guard let context = CGContext(data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8,
                                      bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        context.setFillColor(NSColor(white: 0.97, alpha: 1).cgColor)
        context.fill(CGRect(origin: .zero, size: size))
        for row in 0..<6 {
            context.setFillColor(NSColor(white: 0.8, alpha: 1).cgColor)
            context.fill(CGRect(x: 24, y: 24 + CGFloat(row) * 28, width: CGFloat(120 + (row * 37 + seed * 29) % 150), height: 10))
        }
        context.setFillColor(NSColor(hex: Brand.Hex.blue).withAlphaComponent(0.5).cgColor)
        context.fill(CGRect(x: 24, y: 150, width: 140, height: 14))
        guard let image = context.makeImage() else { return nil }
        return NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
    }

    /// Penyimpanan sekali pakai, terpisah dari trial dan lisensi yang asli.
    private static func previewDefaults() -> UserDefaults? {
        let suite = "com.redactsnap.app.preview"
        let defaults = UserDefaults(suiteName: suite)
        defaults?.removePersistentDomain(forName: suite)
        return defaults
    }

    private static func showPermission(_ name: String) {
        let granted = name == "permission-restart"
        let model = PermissionModel(isGranted: { granted }, requestAccess: {}, pollNanoseconds: 50_000_000,
                                    maxPolls: 100_000)
        let permission = PermissionWindow(model: model) {}
        window = permission
        permission.show()
        if name != "permission" {
            model.openSystemSettings()
        }
    }

    private static func showLicense(_ name: String) {
        guard let defaults = previewDefaults() else { return }
        let gate = LicenseGate(defaults: defaults)
        if name == "license-activated" {
            gate.store.save(LicenseActivation(id: "preview"))
        }
        let model = LicenseModel(gate: gate, provider: RejectingProvider(),
                                 checkoutURL: LicenseConfiguration.current?.checkoutURL)
        let license = LicenseWindow(gate: gate, model: model) {}
        window = license
        license.show()
        if name == "license-error" {
            model.key = "RSNAP-XXXX-XXXX"
            Task { await model.activate() }
        }
    }
}
#endif
