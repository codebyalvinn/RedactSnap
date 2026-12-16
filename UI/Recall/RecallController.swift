import AppKit
import Combine
import SwiftUI

/// Recall HUD (`⌥⌘X`): panel mengambang di pojok kanan bawah, bisa menerima papan ketik tanpa mengaktifkan app.
@MainActor
final class RecallController {
    private let history: SnapHistory
    private var panel: MenuPanel?
    private var model: RecallModel?
    private let timer = AutoDismissTimer()
    private let genie = GenieAnimator()
    private var isDragging = false
    private var isCollapsed = false
    private var localMonitor: Any?

    /// Dipasang AppDelegate: Edit snap yang sedang tampil.
    var onEdit: (UUID) -> Void = { _ in }

    var isVisible: Bool { panel != nil }

    /// Genie Recall HUD menuju pojok kanan-bawah layar, sama dengan Quick-HUD.
    private func genieTarget(fallback: CGPoint) -> CGPoint {
        guard let area = (panel?.screen ?? NSScreen.main)?.visibleFrame else { return fallback }
        return GenieGeometry.destination(cornerOf: area)
    }

    init(history: SnapHistory) {
        self.history = history
    }

    /// Hotkey: buka, atau tutup bila sudah tampil.
    func toggle() {
        isVisible ? dismiss(animated: true) : show()
    }

    func show() {
        dismiss(animated: false)
        let model = RecallModel(history: history)
        self.model = model
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { $0.frame.contains(mouse) } ?? NSScreen.main
        guard let area = screen?.visibleFrame else { return }

        let panel = MenuPanel()
        panel.level = .floating
        panel.cornerRadius = HUDLayout.cornerRadius
        panel.onCancel = { [weak self] in self?.dismiss(animated: true) }
        panel.onKey = { [weak self] event in self?.handleKey(event) ?? false }
        let view = RecallView(model: model, availableHeight: max(area.height - 160, 100),
                              onClose: { [weak self] in self?.dismiss(animated: true) },
                              onEdit: { [weak self] in if let id = self?.model?.currentID { self?.onEdit(id) } },
                              onDrag: { [weak self] phase in self?.drag(phase) })
        let hosting = FirstMouseHostingView(rootView: view)
        hosting.hoverTracker.onChange = { [weak self] inside in self?.hoverChanged(inside) }
        panel.contentView = hosting
        let size = hosting.fittingSize
        let target = NSRect(x: area.maxX - size.width - 20, y: area.minY + 20, width: size.width, height: size.height)
        panel.alphaValue = 0
        panel.setFrame(target.offsetBy(dx: 0, dy: Motion.isReduced ? 0 : -8), display: true)
        panel.makeKeyAndOrderFront(nil)
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Motion.duration(0.18)
            panel.animator().alphaValue = 1
            panel.animator().setFrame(target, display: true)
        } completionHandler: { [weak self] in
            panel.invalidateShadow()
            // Gambar yang selesai dimuat selama animasi: ukurannya tadi ditimpa oleh target animasi.
            MainActor.assumeIsolated { self?.resizeToFit() }
        }
        anchor = CGPoint(x: target.maxX, y: target.minY)
        self.panel = panel
        model.load()
        // Ukuran mengikuti gambar yang selesai dimuat.
        sizeObserver = model.objectWillChange.sink { [weak self] _ in
            DispatchQueue.main.async { self?.resizeToFit() }
        }
        timer.onFire = { [weak self] in self?.timerFired() }
        timer.start(seconds: model.isEmpty ? 2 : 8)
        // Klik di luar menutup.
        localMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            Task { @MainActor in self?.dismiss(animated: true) }
        }
    }

    private var sizeObserver: AnyCancellable?
    /// Pojok kanan-bawah tempat Recall menempel.
    private var anchor = CGPoint.zero

    private func resizeToFit() {
        guard let panel, let hosting = panel.contentView, !isCollapsed else { return }
        hosting.layoutSubtreeIfNeeded()
        let size = hosting.fittingSize
        guard abs(size.width - panel.frame.width) > 0.5 || abs(size.height - panel.frame.height) > 0.5 else { return }
        panel.setFrame(HUDLayout.anchoredFrame(size: size, anchor: anchor, area: panel.screen?.visibleFrame),
                       display: true, animate: false)
        panel.invalidateShadow()
    }

    func dismiss(animated: Bool) {
        timer.cancel()
        genie.cancel()
        isDragging = false
        isCollapsed = false
        sizeObserver = nil
        if let localMonitor { NSEvent.removeMonitor(localMonitor) }
        localMonitor = nil
        model?.release()
        model = nil
        guard let panel else { return }
        self.panel = nil
        let finish = {
            panel.orderOut(nil)
            panel.contentView = nil
            MemoryRelief.trim()
        }
        guard animated else { return finish() }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Motion.duration(0.18)
            panel.animator().alphaValue = 0
        } completionHandler: { finish() }
    }

    // MARK: Keyboard

    private func handleKey(_ event: NSEvent) -> Bool {
        guard let model else { return false }
        timer.start(seconds: 8)
        switch event.keyCode {
        case 123: model.move(.previous)
        case 124: model.move(.next)
        case 36, 76: model.copy()
        case 51, 117: withAnimation(Motion.spring) { model.delete() }
        case 14: // E
            if let id = model.currentID { onEdit(id) }
        default: return false
        }
        return true
    }

    // MARK: Auto-dismiss dan drag

    private func hoverChanged(_ inside: Bool) {
        guard !isDragging, model?.isEmpty == false else { return }
        inside ? timer.cancel() : timer.start(seconds: 8)
    }

    private func timerFired() {
        if let panel, panel.frame.contains(NSEvent.mouseLocation), model?.isEmpty == false {
            timer.start(seconds: 8)
        } else {
            dismiss(animated: true)
        }
    }

    private func drag(_ phase: DragPhase) {
        switch phase {
        case .began:
            isDragging = true
            timer.cancel()
        case .moved(let point):
            guard isDragging, !isCollapsed, let panel, !panel.frame.contains(point) else { return }
            isCollapsed = true
            let snapshot = Motion.isReduced ? nil : panel.snapshot(ofScreenRect: panel.frame, cornerRadius: HUDLayout.cornerRadius)
            panel.ignoresMouseEvents = true
            panel.alphaValue = 0
            if let snapshot {
                genie.run(snapshot, source: panel.frame, target: genieTarget(fallback: point), reversed: false) {}
            }
        case .ended(let success):
            isDragging = false
            if success {
                DispatchQueue.main.async { [weak self] in self?.dismiss(animated: false) }
            } else if isCollapsed, let panel {
                let finish: () -> Void = { [weak self, weak panel] in
                    guard let self, let panel, self.panel === panel else { return }
                    self.isCollapsed = false
                    panel.ignoresMouseEvents = false
                    panel.alphaValue = 1
                    self.hoverChanged(panel.frame.contains(NSEvent.mouseLocation))
                }
                if !Motion.isReduced, let snapshot = panel.snapshot(ofScreenRect: panel.frame, cornerRadius: HUDLayout.cornerRadius) {
                    genie.run(snapshot, source: panel.frame, target: genieTarget(fallback: NSEvent.mouseLocation), reversed: true, completion: finish)
                } else {
                    finish()
                }
            }
        }
    }
}
