import AppKit

/// Siklus hidup Quick-HUD: tampil, auto-dismiss 8 dtk (dijeda saat hover), dan tutup.
@MainActor
final class HUDPresenter {
    private var panel: QuickHUDPanel?
    /// `weak`: setelah HUD ditutup, gambar ikut terlepas.
    private weak var model: HUDModel?
    private let timer = AutoDismissTimer()
    /// Selama drag-out, HUD tidak boleh hilang.
    private var isDragging = false

    var isVisible: Bool { panel != nil }

    func show(_ model: HUDModel) {
        let panel = panel ?? QuickHUDPanel()
        self.panel = panel
        self.model = model
        panel.show(
            model: model,
            onClose: { [weak self] in self?.dismiss(animated: true) },
            onHover: { [weak self] inside in self?.hoverChanged(inside) },
            onDragChanged: { [weak self] dragging in self?.dragChanged(dragging) }
        )
        timer.onFire = { [weak self] in self?.timerFired() }
        // Selama masih menyiapkan, HUD tidak boleh hilang sendiri.
        if model.status == .preparing {
            timer.cancel()
        } else {
            timer.start()
        }
    }

    func dismiss(animated: Bool) {
        timer.cancel()
        isDragging = false
        panel?.dismiss(animated: animated)
        panel = nil
    }

    /// Redaksi baru dimulai: toggle lama yang masih dirender tidak boleh menimpa clipboard.
    func supersede() {
        model?.supersede()
    }

    private func dragChanged(_ dragging: Bool) {
        isDragging = dragging
        if dragging {
            timer.cancel()
        } else if let panel {
            hoverChanged(panel.frame.contains(NSEvent.mouseLocation))
        }
    }

    private func hoverChanged(_ inside: Bool) {
        guard !isDragging else { return }
        if inside {
            timer.cancel()
        } else if model?.status != .preparing {
            timer.start()
        }
    }

    private func timerFired() {
        // Pengaman bila event hover terlewat: jangan hilang selama kursor masih di atasnya.
        if let panel, panel.frame.contains(NSEvent.mouseLocation) {
            timer.start()
        } else {
            dismiss(animated: true)
        }
    }
}
