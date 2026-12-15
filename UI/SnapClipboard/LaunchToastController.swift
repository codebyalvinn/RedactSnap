import AppKit
import SwiftUI

/// Menampilkan toast launch pertama di bawah ikon menu bar selama 6 detik.
@MainActor
final class LaunchToastController {
    static let flagKey = "hasShownLaunchToast"

    private var panel: MenuPanel?
    private var task: Task<Void, Never>?

    /// Hanya sekali; penanda disimpan di defaults (terpisah per suite uji).
    static func shouldShow(defaults: UserDefaults = AppDefaults.store) -> Bool {
        !defaults.bool(forKey: flagKey)
    }

    func show(model: ShelfModel, statusItem: CGRect, defaults: UserDefaults = AppDefaults.store) {
        guard panel == nil else { return }
        defaults.set(true, forKey: Self.flagKey)
        let panel = MenuPanel()
        panel.level = .popUpMenu
        panel.onCancel = { [weak self] in self?.hide() }
        let hosting = FirstMouseHostingView(rootView: LaunchToastView(model: model) { [weak self] in self?.hide() })
        panel.contentView = hosting
        let screen = NSScreen.screens.first { $0.frame.intersects(statusItem) } ?? NSScreen.main
        let frame = PanelPlacement.toastFrame(size: hosting.fittingSize, statusItem: statusItem,
                                              visible: screen?.visibleFrame ?? CGRect(x: 0, y: 0, width: 1440, height: 900))
        panel.alphaValue = 0
        panel.setFrame(frame.offsetBy(dx: 0, dy: Motion.isReduced ? 0 : 8), display: false)
        panel.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Motion.duration(0.2)
            panel.animator().alphaValue = 1
            panel.animator().setFrame(frame, display: true)
        } completionHandler: { panel.invalidateShadow() }
        self.panel = panel
        task = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(6 * 1_000_000_000))
            guard !Task.isCancelled else { return }
            self?.hide()
        }
    }

    func hide() {
        task?.cancel()
        guard let panel else { return }
        self.panel = nil
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Motion.duration(0.15)
            panel.animator().alphaValue = 0
        } completionHandler: {
            panel.orderOut(nil)
            panel.contentView = nil
        }
    }
}
