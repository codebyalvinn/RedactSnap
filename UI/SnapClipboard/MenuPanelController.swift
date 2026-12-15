import AppKit
import Combine
import SwiftUI

/// Menampilkan dropdown kaca di bawah ikon menu bar, plus jendela panduan di sampingnya.
/// Seluruh isi dilepas saat ditutup (thumbnail tidak tertinggal di RAM).
@MainActor
final class MenuPanelController: NSObject {
    private static let gap: CGFloat = 6
    private static let screenMargin: CGFloat = 8

    private let model: MenuModel
    private let anchor: () -> NSRect
    private let willShow: () -> Void
    private var panel: MenuPanel?
    private var guidePanel: MenuPanel?
    private var eventMonitors: [Any] = []
    private var spaceObserver: NSObjectProtocol?
    private var observers: [AnyCancellable] = []
    private var guideTask: Task<Void, Never>?
    private var isRowHovered = false
    private var isGuideHovered = false
    private var isGuidePinned = false
    private var suppressHover = false

    var isShown: Bool { panel != nil }
    var onVisibilityChange: ((Bool) -> Void)?

    init(model: MenuModel, anchor: @escaping () -> NSRect, willShow: @escaping () -> Void) {
        self.model = model
        self.anchor = anchor
        self.willShow = willShow
        super.init()
        model.onGuideRowHover = { [weak self] inside in self?.rowHoverChanged(inside) }
        model.onGuideClick = { [weak self] in self?.guideClicked() }
    }

    func toggle() {
        isShown ? hide() : show()
    }

    func show() {
        guard panel == nil else { return }
        willShow()
        model.history.purgeExpired()

        let panel = MenuPanel()
        panel.onCancel = { [weak self] in self?.hide() }
        let hosting = FirstMouseHostingView(rootView: MenuPanelView(model: model))
        panel.contentView = hosting
        let size = hosting.fittingSize
        let frame = Self.frame(for: size, below: anchor())
        panel.setFrame(frame, display: false)
        self.panel = panel

        if Motion.isReduced {
            panel.alphaValue = 0
        } else {
            panel.alphaValue = 0
            panel.setFrame(frame.offsetBy(dx: 0, dy: 8), display: false)
        }
        panel.makeKeyAndOrderFront(nil)
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Motion.duration(0.16)
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().alphaValue = 1
            panel.animator().setFrame(frame, display: true)
        } completionHandler: { panel.invalidateShadow() }

        installMonitors()
        // Tinggi berubah saat daftar bertambah/berkurang: ikuti dengan ukuran isi.
        observers = [model.history.objectWillChange.sink { [weak self] _ in
            DispatchQueue.main.async { self?.resizeToFit() }
        }]
        onVisibilityChange?(true)
    }

    func hide(animated: Bool = true) {
        guard let panel else { return }
        self.panel = nil
        observers = []
        removeMonitors()
        resetGuideState()
        let guide = guidePanel
        guidePanel = nil
        let finish = {
            panel.orderOut(nil)
            panel.contentView = nil
            guide?.orderOut(nil)
            guide?.contentView = nil
        }
        onVisibilityChange?(false)
        guard animated else { return finish() }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Motion.duration(0.12)
            panel.animator().alphaValue = 0
            guide?.animator().alphaValue = 0
        } completionHandler: { finish() }
    }

    // MARK: Ukuran dan posisi

    private func resizeToFit() {
        guard let panel, let hosting = panel.contentView else { return }
        let size = hosting.fittingSize
        guard abs(size.height - panel.frame.height) > 0.5 else { return }
        var frame = panel.frame
        frame.origin.y = frame.maxY - size.height
        frame.size = size
        panel.setFrame(frame, display: true, animate: !Motion.isReduced)
        panel.invalidateShadow()
        positionGuide()
    }

    /// Rata kanan dengan ikon, di bawah menu bar, dan selalu di dalam layar.
    static func frame(for size: NSSize, below anchor: NSRect) -> NSRect {
        let screen = NSScreen.screens.first { $0.frame.intersects(anchor) } ?? NSScreen.main
        let area = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        var x = anchor.maxX - size.width
        x = min(max(x, area.minX + screenMargin), area.maxX - size.width - screenMargin)
        let top = min(anchor.minY, area.maxY) - gap
        return NSRect(x: x, y: max(top - size.height, area.minY + screenMargin), width: size.width, height: size.height)
    }

    // MARK: Tutup saat klik di luar

    private func installMonitors() {
        let mask: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        if let global = NSEvent.addGlobalMonitorForEvents(matching: mask, handler: { [weak self] _ in
            Task { @MainActor in self?.hide() }
        }) { eventMonitors.append(global) }
        if let local = NSEvent.addLocalMonitorForEvents(matching: mask, handler: { [weak self] event in
            guard let self else { return event }
            let inside = event.window === self.panel || event.window === self.guidePanel
            // Klik pada ikon menu bar ditangani tombolnya sendiri (toggle).
            let onStatusItem = event.window?.className.contains("StatusBar") == true
            if !inside && !onStatusItem { self.hide() }
            return event
        }) { eventMonitors.append(local) }
        spaceObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.hide(animated: false) }
        }
    }

    private func removeMonitors() {
        eventMonitors.forEach(NSEvent.removeMonitor)
        eventMonitors = []
        if let spaceObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(spaceObserver)
        }
        spaceObserver = nil
    }

    // MARK: Jendela panduan

    #if DEBUG
    func pinGuideForPreview() {
        guideClicked()
    }
    #endif

    private func rowHoverChanged(_ inside: Bool) {
        isRowHovered = inside
        if !inside { suppressHover = false }
        updateGuide()
    }

    private func guideHoverChanged(_ inside: Bool) {
        isGuideHovered = inside
        updateGuide()
    }

    /// Klik "mengunci" panduan agar tetap terbuka; klik lagi menutupnya.
    private func guideClicked() {
        if isGuidePinned {
            isGuidePinned = false
            // Kursor masih di atas tombol: jangan langsung terbuka lagi karena hover.
            suppressHover = true
        } else {
            isGuidePinned = true
        }
        updateGuide(immediately: true)
    }

    private func updateGuide(immediately: Bool = false) {
        let wanted = isGuidePinned || ((isRowHovered || isGuideHovered) && !suppressHover)
        guideTask?.cancel()
        guideTask = Task { [weak self] in
            if !immediately {
                try? await Task.sleep(nanoseconds: wanted ? 120_000_000 : 250_000_000)
            }
            guard !Task.isCancelled, let self else { return }
            wanted ? self.showGuide() : self.hideGuide()
        }
    }

    private func showGuide() {
        guard panel != nil, guidePanel == nil else { return }
        let guide = MenuPanel()
        guide.level = .popUpMenu
        guide.onCancel = { [weak self] in self?.hide() }
        let hosting = FirstMouseHostingView(rootView: GuideView(onHover: { [weak self] inside in
            self?.guideHoverChanged(inside)
        }))
        guide.contentView = hosting
        guidePanel = guide
        let frame = guideFrame(size: hosting.fittingSize)
        let offset: CGFloat = Motion.isReduced ? 0 : (frame.minX >= (panel?.frame.maxX ?? 0) ? -8 : 8)
        guide.alphaValue = 0
        guide.setFrame(frame.offsetBy(dx: offset, dy: 0), display: false)
        guide.orderFrontRegardless()
        model.setGuideVisible(true)
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Motion.duration(0.16)
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            guide.animator().alphaValue = 1
            guide.animator().setFrame(frame, display: true)
        } completionHandler: { guide.invalidateShadow() }
    }

    private func hideGuide() {
        model.setGuideVisible(false)
        guard let guide = guidePanel else { return }
        guidePanel = nil
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Motion.duration(0.12)
            guide.animator().alphaValue = 0
        } completionHandler: {
            guide.orderOut(nil)
            guide.contentView = nil
        }
    }

    private func positionGuide() {
        guard let guide = guidePanel, let hosting = guide.contentView else { return }
        guide.setFrame(guideFrame(size: hosting.fittingSize), display: true)
    }

    /// Di kanan tombol Guide; bila tidak muat (ikon ada di tepi kanan layar), pindah ke kiri panel.
    private func guideFrame(size: NSSize) -> NSRect {
        guard let panel else { return NSRect(origin: .zero, size: size) }
        let area = (panel.screen ?? NSScreen.main)?.visibleFrame ?? panel.frame
        let rowTop = panel.frame.maxY - model.guideRowFrame.minY
        var y = rowTop + 8 - size.height
        y = min(max(y, area.minY + Self.screenMargin), area.maxY - size.height - Self.screenMargin)
        var x = panel.frame.maxX + Self.gap
        if x + size.width > area.maxX - Self.screenMargin {
            x = panel.frame.minX - Self.gap - size.width
        }
        return NSRect(x: x, y: y, width: size.width, height: size.height)
    }

    private func resetGuideState() {
        guideTask?.cancel()
        isRowHovered = false
        isGuideHovered = false
        isGuidePinned = false
        suppressHover = false
        model.setGuideVisible(false)
    }
}
