import AppKit

/// Ikon menu bar dan menunya (BLUEPRINT §3).
@MainActor
final class StatusItemController: NSObject, NSMenuDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let onRedactArea: () -> Void
    private let onGrantPermission: () -> Void
    private let permissionDot = NSView()
    private var grantPermissionItem: NSMenuItem?
    private let licenseGate: LicenseGate
    private let onEnterLicense: () -> Void
    private var licenseStatusItem: NSMenuItem?
    private var enterLicenseItem: NSMenuItem?

    init(
        isHotKeyAvailable: Bool,
        licenseGate: LicenseGate,
        onRedactArea: @escaping () -> Void,
        onGrantPermission: @escaping () -> Void,
        onEnterLicense: @escaping () -> Void
    ) {
        self.licenseGate = licenseGate
        self.onEnterLicense = onEnterLicense
        self.onRedactArea = onRedactArea
        self.onGrantPermission = onGrantPermission
        super.init()

        let image = NSImage(systemSymbolName: "eye.slash.fill", accessibilityDescription: "RedactSnap")
        image?.isTemplate = true
        statusItem.button?.image = image
        statusItem.menu = makeMenu(isHotKeyAvailable: isHotKeyAvailable)
        installPermissionDot()
    }

    /// Titik kuning pada ikon + item "Grant Screen Recording…".
    func setNeedsPermission(_ needsPermission: Bool) {
        permissionDot.isHidden = !needsPermission
        grantPermissionItem?.isHidden = !needsPermission
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        if !permissionDot.isHidden, PermissionGate.isGranted {
            setNeedsPermission(false)
        }
        updateLicenseItems()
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

    private func makeMenu(isHotKeyAvailable: Bool) -> NSMenu {
        let menu = NSMenu()
        menu.autoenablesItems = false
        menu.delegate = self

        if !isHotKeyAvailable {
            menu.addItem(makeDisabledItem("⌘⇧X unavailable"))
        }

        let redact = makeItem("Redact Area", action: #selector(redactArea), key: isHotKeyAvailable ? "x" : "")
        redact.keyEquivalentModifierMask = [.command, .shift]
        menu.addItem(redact)

        let grant = makeItem("Grant Screen Recording…", action: #selector(grantPermission), key: "")
        grant.isHidden = true
        menu.addItem(grant)
        grantPermissionItem = grant
        menu.addItem(.separator())

        let status = makeDisabledItem("")
        menu.addItem(status)
        licenseStatusItem = status
        let enter = makeItem("Enter License Key…", action: #selector(enterLicense), key: "")
        menu.addItem(enter)
        enterLicenseItem = enter
        updateLicenseItems()
        menu.addItem(.separator())

        menu.addItem(makeItem("About RedactSnap", action: #selector(showAbout), key: ""))
        menu.addItem(makeItem("Quit", action: #selector(quit), key: "q"))
        return menu
    }

    private func updateLicenseItems() {
        licenseStatusItem?.title = licenseGate.menuTitle
        enterLicenseItem?.isHidden = licenseGate.isLicensed
    }

    private func makeItem(_ title: String, action: Selector, key: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        return item
    }

    private func makeDisabledItem(_ title: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.isEnabled = false
        return item
    }

    @objc private func redactArea() {
        onRedactArea()
    }

    @objc private func grantPermission() {
        onGrantPermission()
    }

    @objc private func enterLicense() {
        onEnterLicense()
    }

    @objc private func showAbout() {
        NSApp.activate(ignoringOtherApps: true)
        NSApp.orderFrontStandardAboutPanel(nil)
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
