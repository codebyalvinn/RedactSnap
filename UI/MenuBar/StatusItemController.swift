import AppKit

/// Ikon menu bar. Kliknya membuka panel kaca (Snap Clipboard + menu), bukan NSMenu biasa.
@MainActor
final class StatusItemController: NSObject {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let permissionDot = NSView()
    private let licenseGate: LicenseGate
    private let model: MenuModel
    private var panelController: MenuPanelController?

    init(
        isHotKeyAvailable: Bool,
        licenseGate: LicenseGate,
        history: SnapHistory,
        onRedactArea: @escaping () -> Void,
        onGrantPermission: @escaping () -> Void,
        onEnterLicense: @escaping () -> Void
    ) {
        self.licenseGate = licenseGate
        model = MenuModel(history: history, isHotKeyAvailable: isHotKeyAvailable)
        super.init()

        let image = NSImage(systemSymbolName: "eye.slash.fill", accessibilityDescription: "RedactSnap")
        image?.isTemplate = true
        statusItem.button?.image = image
        statusItem.button?.target = self
        statusItem.button?.action = #selector(togglePanel)
        statusItem.button?.sendAction(on: [.leftMouseDown, .rightMouseDown])
        installPermissionDot()

        // Setiap aksi menutup panel dulu, supaya panel tidak ikut tertangkap atau menutupi jendela baru.
        func closing(_ action: @escaping () -> Void) -> () -> Void {
            { [weak self] in
                self?.panelController?.hide(animated: false)
                action()
            }
        }
        model.actions = MenuActions(
            redactArea: closing(onRedactArea),
            grantPermission: closing(onGrantPermission),
            enterLicense: closing(onEnterLicense),
            showAbout: closing {
                NSApp.activate(ignoringOtherApps: true)
                NSApp.orderFrontStandardAboutPanel(nil)
            },
            quit: closing { NSApp.terminate(nil) }
        )
        let controller = MenuPanelController(model: model, anchor: { [weak self] in self?.anchorFrame() ?? .zero },
                                             willShow: { [weak self] in self?.refreshModel() })
        controller.onVisibilityChange = { [weak self] visible in
            self?.statusItem.button?.highlight(visible)
        }
        panelController = controller
    }

    func setNeedsPermission(_ needsPermission: Bool) {
        permissionDot.isHidden = !needsPermission
        model.needsPermission = needsPermission
    }

    func closePanel() {
        panelController?.hide(animated: false)
    }

    #if DEBUG
    func showPanelForPreview() {
        panelController?.show()
        if ProcessInfo.processInfo.environment["RS_PREVIEW_GUIDE"] != nil {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in self?.panelController?.pinGuideForPreview() }
        }
    }
    #endif

    @objc private func togglePanel() {
        panelController?.toggle()
    }

    private func refreshModel() {
        if !permissionDot.isHidden, PermissionGate.isGranted {
            setNeedsPermission(false)
        }
        model.licenseTitle = licenseGate.menuTitle
        model.isLicensed = licenseGate.isLicensed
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

    // Subview, bukan digambar ke ikon, agar ikon tetap template (ikut mode terang/gelap).
    private func installPermissionDot() {
        guard let button = statusItem.button else { return }
        permissionDot.wantsLayer = true
        permissionDot.layer?.backgroundColor = NSColor.systemYellow.cgColor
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
