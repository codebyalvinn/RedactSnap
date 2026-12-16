import AppKit
import UniformTypeIdentifiers
import ImageIO
import os
import ScreenCaptureKit
import Combine
import SwiftUI

/// Snap Shelf di bawah ikon menu bar, plus flyout `menu ›` dan jendela Guide. Semua isi dilepas saat ditutup.
@MainActor
final class ShelfController: NSObject {
    static let logger = Logger(subsystem: "com.redactsnap.app", category: "genie")

    let model: ShelfModel
    let anchor: () -> NSRect
    private let willShow: () -> Void
    let genie = GenieAnimator()

    var shelf: MenuPanel?
    var flyout: MenuPanel?
    var guide: MenuPanel?
    var eventMonitors: [Any] = []
    var spaceObserver: NSObjectProtocol?
    private var observers: [AnyCancellable] = []
    private var historyObserver: AnyCancellable?
    var scrollObserver: NSObjectProtocol?
    var scrollView: NSScrollView?
    var lastScrollX: CGFloat = 0
    var menuLogic = FlyoutLogic()
    var guideLogic = FlyoutLogic()
    var menuTask: Task<Void, Never>?
    var guideTask: Task<Void, Never>?

    // Drag dari kartu
    var isDragging = false
    var isCollapsed = false
    var dragSnapshot: CGImage?
    /// Potret shelf yang sedang tampil (diambil dari jendela asli lewat ScreenCaptureKit, di luar main thread).
    /// Dipakai saat menutup/drag supaya frame pertama Genie tidak menunggu `cacheDisplay` (50–60 ms di main thread).
    var settledSnapshot: CGImage?
    var snapshotIsFresh = false
    var refreshTask: Task<Void, Never>?
    /// Potret penutupan terakhir, dimampatkan (PNG ±100 KB, bukan CGImage 2 MB) supaya RAM idle tetap rendah.
    /// Dipakai membuka shelf tanpa menunggu pengambilan potret bila isinya sama (kartu, menit, tampilan, ukuran).
    var lastClosed: (png: Data, signature: String)?
    var dragID: UUID?

    var isShown: Bool { shelf != nil }
    var onVisibilityChange: ((Bool) -> Void)?
    /// Drop gagal: Genie selesai kembali ke ikon menu bar.
    var onReturnedToIcon: (() -> Void)?

    init(model: ShelfModel, anchor: @escaping () -> NSRect, willShow: @escaping () -> Void) {
        self.model = model
        self.anchor = anchor
        self.willShow = willShow
        super.init()
        model.onMenuHover = { [weak self] inside in self?.menuLogic.triggerHover(inside); self?.updateFlyout() }
        model.onFlyoutHover = { [weak self] inside in self?.menuLogic.flyoutHover(inside); self?.updateFlyout() }
        model.onMenuClick = { [weak self] in self?.menuLogic.click(); self?.updateFlyout(immediately: true) }
        model.onGuideHover = { [weak self] inside in self?.guideLogic.triggerHover(inside); self?.updateGuide() }
        model.onGuideClick = { [weak self] in self?.guideLogic.click(); self?.updateGuide(immediately: true) }
        model.onCardDragBegan = { [weak self] id, _ in self?.cardDragBegan(id) }
        historyObserver = model.history.$entries.dropFirst().removeDuplicates().sink { [weak self] _ in
            // Snap dihapus atau kedaluwarsa selagi shelf tertutup: potretnya tidak boleh tertinggal di RAM.
            if self?.shelf == nil { self?.lastClosed = nil }
        }
        model.onCardDrag = { [weak self] id, phase in self?.cardDrag(id, phase) }
    }

    func toggle() { isShown ? hide() : show() }

    #if DEBUG
    func openFlyoutForPreview(withGuide: Bool = false) {
        menuLogic.click()
        updateFlyout(immediately: true)
        guard withGuide else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.guideLogic.click()
            self?.updateGuide(immediately: true)
        }
    }
    #endif

    // MARK: Buka / tutup

    func show() {
        guard shelf == nil else { return }
        // Penutupan sebelumnya yang masih berjalan dituntaskan dulu.
        genie.cancel()
        runCloseFinish()
        willShow()
        model.reset()
        model.history.purgeExpired()

        let panel = MenuPanel()
        panel.onCancel = { [weak self] in self?.hide() }
        panel.onKey = { [weak self] event in self?.handleKey(event) ?? false }
        let hosting = FirstMouseHostingView(rootView: ShelfView(model: model))
        panel.contentView = hosting
        let frame = placement(for: hosting.fittingSize)
        panel.setFrame(frame, display: false)
        shelf = panel

        panel.alphaValue = 0
        if Motion.isReduced {
            panel.makeKeyAndOrderFront(nil)
            NSAnimationContext.runAnimationGroup { context in
                context.duration = Motion.duration(0.16)
                panel.animator().alphaValue = 1
            } completionHandler: { panel.invalidateShadow() }
        } else {
            openWithGenie(panel, frame: frame)
        }

        installMonitors()
        observeScroll(in: hosting)
        observers = [model.history.objectWillChange.sink { [weak self] _ in
            DispatchQueue.main.async { self?.updateScrollState(); self?.markSnapshotStale() }
        }]   // hover/seleksi sengaja tidak membuat potret basi: beda kecil, dan memicu potret ulang terus-menerus
        onVisibilityChange?(true)
        DispatchQueue.main.asyncAfter(deadline: .now() + Motion.duration(0.9)) { [weak self, weak panel] in
            guard let self, self.shelf === panel else { return }
            self.model.animatesEntries = true
        }
    }

    /// Jendela asli muncul cepat di bawah potret Genie, lalu potretnya dipudarkan pelan: tanpa lompatan
    /// dan tanpa dua lapis yang bertabrakan di akhir animasi.
    func reveal(_ panel: MenuPanel, crossfade: Bool) {
        guard shelf === panel else { return genie.cancel() }
        panel.ignoresMouseEvents = false
        guard crossfade else {
            panel.alphaValue = 1
            panel.invalidateShadow()
            return
        }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Motion.duration(0.26)
            context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            panel.animator().alphaValue = 1
        } completionHandler: { [weak self, weak panel] in
            MainActor.assumeIsolated {
                guard let self, let panel, self.shelf === panel else { return }
                panel.invalidateShadow()
                self.genie.cancel()   // potret dilepas setelah jendela asli penuh
            }
        }
    }

    private var closeFinish: (() -> Void)?

    private func runCloseFinish() {
        let finish = closeFinish
        closeFinish = nil
        finish?()
    }

    func hide(animated: Bool = true) {
        guard let panel = shelf else { return }
        // Potret sebelum isi dilepas; tidak perlu bila shelf sedang tersembunyi karena drag.
        let wantsSnapshot = animated && !Motion.isReduced && !isCollapsed && panel.alphaValue > 0.99
        let closingSnapshot: CGImage?
        if wantsSnapshot, snapshotIsFresh, let cached = settledSnapshot {
            closingSnapshot = cached     // tanpa pekerjaan di main thread
        } else if wantsSnapshot {
            closingSnapshot = panel.snapshot(ofScreenRect: panel.frame, cornerRadius: MenuPanelBackground.cornerRadius)
        } else {
            closingSnapshot = nil
        }
        refreshTask?.cancel(); refreshTask = nil
        if snapshotIsFresh, let cached = settledSnapshot {
            let sign = signature(frame: panel.frame)
            Task { @MainActor [weak self] in
                let png: Data? = await Task.detached(priority: .utility) {
                    let data = NSMutableData()
                    guard let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil) else { return nil }
                    CGImageDestinationAddImage(destination, cached, nil)
                    return CGImageDestinationFinalize(destination) ? data as Data : nil
                }.value
                if let png { self?.lastClosed = (png, sign) }
            }
        } else {
            lastClosed = nil
        }
        settledSnapshot = nil; snapshotIsFresh = false
        let closingFrame = panel.frame
        shelf = nil
        observers = []
        removeMonitors()
        genie.cancel()
        menuTask?.cancel(); guideTask?.cancel()
        menuLogic.reset(); guideLogic.reset()
        isDragging = false; isCollapsed = false; dragSnapshot = nil
        let flyoutPanel = flyout, guidePanel = guide
        flyout = nil; guide = nil
        scrollView = nil; lastScrollX = 0
        if let scrollObserver { NotificationCenter.default.removeObserver(scrollObserver) }
        scrollObserver = nil
        model.reset()
        let finish: () -> Void = {
            for item in [panel, flyoutPanel, guidePanel].compactMap({ $0 }) {
                item.orderOut(nil)
                item.contentView = nil
            }
            MemoryRelief.trim()
        }
        onVisibilityChange?(false)
        guard animated else { return finish() }
        // Shelf mengerut ke ikon menu bar; flyout dan Guide memudar.
        if let closingSnapshot {
            closeFinish = finish
            panel.alphaValue = 0
            for item in [flyoutPanel, guidePanel].compactMap({ $0 }) { item.alphaValue = 0 }
            genie.run(closingSnapshot, source: closingFrame, target: GenieGeometry.destination(statusItemFrame: anchor()),
                      reversed: false) { [weak self] in self?.runCloseFinish() }
            return
        }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Motion.duration(0.12)
            for item in [panel, flyoutPanel, guidePanel].compactMap({ $0 }) { item.animator().alphaValue = 0 }
        } completionHandler: { finish() }
    }

    private func placement(for size: CGSize) -> CGRect {
        let item = anchor()
        let screen = NSScreen.screens.first { $0.frame.intersects(item) } ?? NSScreen.main
        return PanelPlacement.shelfFrame(size: size, statusItem: item,
                                         visible: screen?.visibleFrame ?? CGRect(x: 0, y: 0, width: 1440, height: 900))
    }

    var visibleArea: CGRect {
        (shelf?.screen ?? NSScreen.main)?.visibleFrame ?? CGRect(x: 0, y: 0, width: 1440, height: 900)
    }
}
