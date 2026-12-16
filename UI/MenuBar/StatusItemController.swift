import AppKit

/// Ikon menu bar. Kliknya membuka Snap Shelf (jendela kaca), bukan NSMenu biasa.
@MainActor
final class StatusItemController: NSObject {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let permissionDot = NSView()
    /// Dipasang AppDelegate: tombol Edit pada kartu (atau `E`).
    var onEdit: (UUID) -> Void = { _ in }
    private let licenseGate: LicenseGate
    private let model: ShelfModel
    private var shelfController: ShelfController?

    init(
        isHotKeyAvailable: Bool,
        isRecallAvailable: Bool,
        licenseGate: LicenseGate,
        history: SnapHistory,
        loginItem: LoginItemControlling = SystemLoginItem(),
        onRedactArea: @escaping () -> Void,
        onRecall: @escaping () -> Void,
        onGrantPermission: @escaping () -> Void,
        onEnterLicense: @escaping () -> Void
    ) {
        self.licenseGate = licenseGate
        model = ShelfModel(history: history, isHotKeyAvailable: isHotKeyAvailable,
                           isRecallAvailable: isRecallAvailable, loginItem: loginItem)
        super.init()

        // Ikon merek (PDF vektor, template): otomatis hitam/putih mengikuti mode dan highlight.
        let image = NSImage(named: "MenuBarIcon")
        image?.isTemplate = true
        image?.size = NSSize(width: 18, height: 18)
        image?.accessibilityDescription = "RedactSnap"
        statusItem.button?.image = image
        statusItem.button?.target = self
        statusItem.button?.action = #selector(togglePanel)
        statusItem.button?.sendAction(on: [.leftMouseDown, .rightMouseDown])
        if let button = statusItem.button {
            button.addTrackingArea(NSTrackingArea(rect: button.bounds, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                                                  owner: self, userInfo: nil))
        }
        installPermissionDot()

        // Setiap aksi menutup shelf dulu, supaya tidak ikut tertangkap atau menutupi jendela baru.
        func closing(_ action: @escaping () -> Void) -> () -> Void {
            { [weak self] in
                self?.shelfController?.hide(animated: false)
                action()
            }
        }
        model.actions = ShelfActions(
            redactArea: closing(onRedactArea),
            recall: closing(onRecall),
            enterLicense: closing(onEnterLicense),
            buy: closing {
                if let url = LicenseConfiguration.current?.checkoutURL { NSWorkspace.shared.open(url) }
            },
            showAbout: closing { [weak self] in self?.showAbout() },
            quit: closing { NSApp.terminate(nil) }
        )
        model.actions.edit = { [weak self] id in
            self?.shelfController?.hide(animated: false)
            self?.onEdit(id)
        }
        let controller = ShelfController(model: model, anchor: { [weak self] in self?.anchorFrame() ?? .zero },
                                         willShow: { [weak self] in self?.refreshModel() })
        controller.onVisibilityChange = { [weak self] visible in
            self?.statusItem.button?.highlight(visible)
        }
        controller.onReturnedToIcon = { [weak self] in self?.pulseIcon() }
        shelfController = controller
        refreshModel()
    }

    /// Haptic trackpad saat kursor masuk ke ikon menu bar.
    @objc func mouseEntered(_ event: NSEvent) { Haptics.tick() }

    func setNeedsPermission(_ needsPermission: Bool) {
        permissionDot.isHidden = !needsPermission
    }

    func closePanel() {
        shelfController?.hide(animated: false)
    }

    /// Letak ikon di layar (koordinat AppKit). Dipakai toast dan Genie kembali ke ikon.
    var iconFrame: CGRect { anchorFrame() }

    var openAtLoginModel: ShelfModel { model }

    #if DEBUG
    func showShelfForPreview() {
        shelfController?.show()
        if ProcessInfo.processInfo.environment["RS_PREVIEW_SELECT"] != nil {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [model] in model.selectedID = model.ids.first }
        }
    }

    func openFlyoutForPreview(withGuide: Bool = false) {
        shelfController?.openFlyoutForPreview(withGuide: withGuide)
    }
    #endif

    @objc private func togglePanel() {
        shelfController?.toggle()
    }

    private func refreshModel() {
        if !permissionDot.isHidden, PermissionGate.isGranted {
            setNeedsPermission(false)
        }
        model.licenseTitle = licenseGate.menuTitle
        model.isLicensed = licenseGate.isLicensed
        model.canBuy = LicenseConfiguration.current != nil
    }

    private func showAbout() {
        let status = NSAttributedString(
            string: licenseGate.isLicensed ? "Licensed ✓" : licenseGate.menuTitle,
            attributes: [.font: NSFont.systemFont(ofSize: 12), .foregroundColor: NSColor.secondaryLabelColor])
        NSApp.activate(ignoringOtherApps: true)
        NSApp.orderFrontStandardAboutPanel(options: [.credits: status])
    }

    /// Letak ikon di layar. Bila ikon tersembunyi (mis. di balik notch), pakai pojok kanan atas layar utama.
    private func anchorFrame() -> NSRect {
        if let button = statusItem.button, let window = button.window {
            let frame = window.convertToScreen(button.convert(button.bounds, to: nil))
            if NSScreen.screens.contains(where: { $0.frame.intersects(frame) }), frame.width > 0 {
                return frame
            }
        }
        let area = NSScreen.main?.frame ?? .zero
        return NSRect(x: area.maxX - 60, y: area.maxY - 24, width: 24, height: 24)
    }

    /// Denyut sekali (1 → 1,15 → 1) sebagai tanda "gambar kembali".
    private func pulseIcon() {
        guard !Motion.isReduced, let layer = statusItem.button?.layer, let bounds = statusItem.button?.bounds else { return }
        let centre = CGPoint(x: bounds.midX, y: bounds.midY)
        func scale(_ factor: CGFloat) -> NSValue {
            var transform = CATransform3DMakeTranslation(centre.x, centre.y, 0)
            transform = CATransform3DScale(transform, factor, factor, 1)
            transform = CATransform3DTranslate(transform, -centre.x, -centre.y, 0)
            return NSValue(caTransform3D: transform)
        }
        let animation = CAKeyframeAnimation(keyPath: "transform")
        animation.values = [scale(1), scale(1.15), scale(1)]
        animation.keyTimes = [0, 0.5, 1]
        animation.duration = Motion.duration(0.2)
        layer.add(animation, forKey: "pulse")
    }

    // Subview, bukan digambar ke ikon, agar ikon tetap template (ikut mode terang/gelap).
    private func installPermissionDot() {
        guard let button = statusItem.button else { return }
        permissionDot.wantsLayer = true
        permissionDot.layer?.backgroundColor = NSBrand.permissionDot.cgColor
        permissionDot.layer?.cornerRadius = 3
        permissionDot.isHidden = true
        permissionDot.translatesAutoresizingMaskIntoConstraints = false
        button.addSubview(permissionDot)
        NSLayoutConstraint.activate([
            permissionDot.widthAnchor.constraint(equalToConstant: 6),
            permissionDot.heightAnchor.constraint(equalToConstant: 6),
            permissionDot.trailingAnchor.constraint(equalTo: button.trailingAnchor, constant: -2),
            permissionDot.topAnchor.constraint(equalTo: button.topAnchor, constant: 3)
        ])
    }
}
