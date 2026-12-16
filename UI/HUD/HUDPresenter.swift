import AppKit
import SwiftUI

/// Siklus hidup Quick-HUD: tampil (dengan transisi), auto-dismiss 8 dtk (dijeda saat hover),
/// bersembunyi selama drag-out, dan tutup.
@MainActor
final class HUDPresenter {
    private var panel: QuickHUDPanel?
    /// `weak`: setelah HUD ditutup, gambar ikut terlepas.
    private weak var model: HUDModel?
    private let timer = AutoDismissTimer()
    private let flight = FlightAnimator()
    private let genie = GenieAnimator()
    /// Selama drag-out, HUD tidak boleh hilang.
    private var isDragging = false
    /// HUD disembunyikan karena gambarnya sedang dibawa ke luar.
    private var isCollapsed = false

    /// Dipasang AppDelegate: tombol Edit ditekan.
    var onEdit: () -> Void = {}

    var isVisible: Bool { panel != nil }

    /// Serah terima gambar asli ke editor lalu menutup HUD tanpa animasi (timer dibatalkan dulu).
    func handOffToEditor() -> EditorHandoff? {
        timer.cancel()
        guard let handoff = model?.handOffToEditor() else { return nil }
        dismiss(animated: false)
        return handoff
    }

    /// Genie Quick-HUD selalu menuju pojok kanan-bawah layar (tempat HUD berada).
    private func genieTarget(fallback: CGPoint, panel target: QuickHUDPanel? = nil) -> CGPoint {
        guard let area = ((target ?? panel)?.screen ?? NSScreen.main)?.visibleFrame else { return fallback }
        return GenieGeometry.destination(cornerOf: area)
    }

    /// `source`: area layar yang tadi diseleksi, asal transisi ke pratinjau.
    func show(_ model: HUDModel, flyingFrom source: CGRect? = nil) {
        genie.cancel()
        finishClosing()
        let panel = panel ?? QuickHUDPanel()
        self.panel = panel
        self.model = model
        let flies = source != nil && model.image != nil && !Motion.isReduced
        model.isPreviewHidden = flies
        let preview = panel.show(
            model: model,
            animatesSlide: !flies,
            onClose: { [weak self] in self?.dismiss(animated: true) },
            onEdit: { [weak self] in self?.onEdit() },
            onHover: { [weak self] inside in self?.hoverChanged(inside) },
            onDrag: { [weak self] phase in self?.drag(phase) }
        )
        if flies, let source, let image = model.image, let preview {
            flight.fly(image, from: source, to: preview) { [weak model] in
                model?.isPreviewHidden = false
            }
        } else {
            model.isPreviewHidden = false
        }
        timer.onFire = { [weak self] in self?.timerFired() }
        // Selama masih menyiapkan, HUD tidak boleh hilang sendiri.
        if model.status == .preparing {
            timer.cancel()
        } else {
            timer.start()
        }
    }

    /// Panel yang sedang menutup lewat Genie (sudah tak terlihat; dilepas saat animasi selesai).
    private var closingPanel: QuickHUDPanel?

    private func finishClosing() {
        closingPanel?.dismiss(animated: false)
        closingPanel = nil
    }

    /// Menutup HUD. Dengan `animated`, HUD mengerut ke pojok kanan-bawah layar (Genie yang sama dengan drag gagal).
    func dismiss(animated: Bool) {
        collapseWork?.cancel()
        collapseWork = nil
        timer.cancel()
        flight.cancel()
        genie.cancel()
        finishClosing()
        isDragging = false
        isCollapsed = false
        let closing = panel
        panel = nil
        if animated, !Motion.isReduced, let closing, let snapshot = closing.snapshot() {
            closingPanel = closing
            let target = genieTarget(fallback: NSEvent.mouseLocation, panel: closing)
            let source = closing.frame
            closing.setHidden(true)
            genie.run(snapshot, source: source, target: target, reversed: false) { [weak self] in self?.finishClosing() }
        } else {
            closing?.dismiss(animated: animated)
        }
        MemoryRelief.trim(after: 1.5)
    }

    /// Redaksi baru dimulai: toggle lama yang masih dirender tidak boleh menimpa clipboard.
    func supersede() {
        model?.supersede()
    }

    private func drag(_ phase: DragPhase) {
        switch phase {
        case .began:
            isDragging = true
            timer.cancel()
        case .moved(let point):
            if isDragging, !isCollapsed, let panel, !panel.frame.contains(point) {
                collapse(panel, toward: point)
            }
        case .ended(let success):
            isDragging = false
            if success {
                // Ditunda satu putaran: sumber drag masih sedang dipanggil sistem.
                DispatchQueue.main.async { [weak self] in self?.dismiss(animated: false) }
            } else if isCollapsed, let panel {
                restore(panel)
            } else if let panel {
                hoverChanged(panel.frame.contains(NSEvent.mouseLocation))
            }
        }
    }

    /// Jendela tetap ada (sumber drag), hanya disembunyikan.
    private func collapse(_ panel: QuickHUDPanel, toward point: CGPoint) {
        isCollapsed = true
        flight.cancel()
        let snapshot = Motion.isReduced ? nil : panel.snapshot()
        panel.setHidden(true)
        if let snapshot {
            genie.run(snapshot, source: panel.frame, target: genieTarget(fallback: point), reversed: false) {}
        }
    }

    private func restore(_ panel: QuickHUDPanel) {
        isCollapsed = false
        model?.isPreviewHidden = false
        let finish: () -> Void = { [weak self, weak panel] in
            guard let self, let panel, self.panel === panel else { return }
            panel.setHidden(false)
            self.hoverChanged(panel.frame.contains(NSEvent.mouseLocation))
        }
        if !Motion.isReduced, let snapshot = panel.snapshot() {
            genie.run(snapshot, source: panel.frame, target: genieTarget(fallback: NSEvent.mouseLocation), reversed: true, completion: finish)
        } else {
            finish()
        }
    }

    /// Morph ringkas ↔ besar: isi SwiftUI dan jendela memakai kurva dan durasi yang sama.
    static let morph = Animation.easeInOut(duration: 0.3)
    /// Setelah kursor keluar, HUD menunggu sebelum kembali mengecil.
    private static let collapseDelay: TimeInterval = 1.0
    private var collapseWork: DispatchWorkItem?

    private func setExpanded(_ expanded: Bool) {
        guard let model, model.image != nil, model.isExpanded != expanded else { return }
        if Motion.isReduced { model.isExpanded = expanded } else { withAnimation(Self.morph) { model.isExpanded = expanded } }
        // Jendela mengikuti ukuran isi tiap frame (dijangkarkan di pojok); ini hanya merapikan ukuran akhir.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.36) { [weak self] in self?.panel?.refit(animated: false) }
    }

    private func hoverChanged(_ inside: Bool) {
        guard !isDragging else { return }
        collapseWork?.cancel()
        collapseWork = nil
        if inside {
            setExpanded(true)
        } else if model?.isExpanded == true {
            let work = DispatchWorkItem { [weak self] in
                guard let self, !self.isDragging else { return }
                // Kursor kembali masuk selama jeda: tetap besar.
                if let panel = self.panel, panel.frame.contains(NSEvent.mouseLocation) { return }
                self.setExpanded(false)
            }
            collapseWork = work
            DispatchQueue.main.asyncAfter(deadline: .now() + Self.collapseDelay, execute: work)
        }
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
