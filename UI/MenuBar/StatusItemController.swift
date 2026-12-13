import AppKit

/// Ikon menu bar dan menunya (BLUEPRINT §3).
@MainActor
final class StatusItemController: NSObject {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let onRedactArea: () -> Void

    init(isHotKeyAvailable: Bool, onRedactArea: @escaping () -> Void) {
        self.onRedactArea = onRedactArea
        super.init()

        let image = NSImage(systemSymbolName: "eye.slash.fill", accessibilityDescription: "RedactSnap")
        image?.isTemplate = true
        statusItem.button?.image = image
        statusItem.menu = makeMenu(isHotKeyAvailable: isHotKeyAvailable)
    }

    private func makeMenu(isHotKeyAvailable: Bool) -> NSMenu {
        let menu = NSMenu()
        menu.autoenablesItems = false

        if !isHotKeyAvailable {
            menu.addItem(makeDisabledItem("⌘⇧X unavailable"))
        }

        let redact = makeItem("Redact Area", action: #selector(redactArea), key: isHotKeyAvailable ? "x" : "")
        redact.keyEquivalentModifierMask = [.command, .shift]
        menu.addItem(redact)
        menu.addItem(.separator())

        // Placeholder sampai TrialCounter & LicenseWindow dibuat (H4S1).
        menu.addItem(makeDisabledItem("Trial: 20 of 20 left"))
        menu.addItem(makeDisabledItem("Enter License Key…"))
        menu.addItem(.separator())

        menu.addItem(makeItem("About RedactSnap", action: #selector(showAbout), key: ""))
        menu.addItem(makeItem("Quit", action: #selector(quit), key: "q"))
        return menu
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

    @objc private func showAbout() {
        NSApp.activate(ignoringOtherApps: true)
        NSApp.orderFrontStandardAboutPanel(nil)
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
