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
    private static let logger = Logger(subsystem: "com.redactsnap.app", category: "genie")

    private let model: ShelfModel
    private let anchor: () -> NSRect
    private let willShow: () -> Void
    private let genie = GenieAnimator()

    private var shelf: MenuPanel?
    private var flyout: MenuPanel?
    private var guide: MenuPanel?
    private var eventMonitors: [Any] = []
    private var spaceObserver: NSObjectProtocol?
    private var observers: [AnyCancellable] = []
    private var scrollObserver: NSObjectProtocol?
    private var scrollView: NSScrollView?
    private var menuLogic = FlyoutLogic()
    private var guideLogic = FlyoutLogic()
    private var menuTask: Task<Void, Never>?
    private var guideTask: Task<Void, Never>?

    // Drag dari kartu
    private var isDragging = false
    private var isCollapsed = false
    private var dragSnapshot: CGImage?
    /// Potret shelf yang sedang tampil (diambil dari jendela asli lewat ScreenCaptureKit, di luar main thread).
    /// Dipakai saat menutup/drag supaya frame pertama Genie tidak menunggu `cacheDisplay` (50–60 ms di main thread).
    private var settledSnapshot: CGImage?
    private var snapshotIsFresh = false
    private var refreshTask: Task<Void, Never>?
    /// Potret penutupan terakhir, dimampatkan (PNG ±100 KB, bukan CGImage 2 MB) supaya RAM idle tetap rendah.
    /// Dipakai membuka shelf tanpa menunggu pengambilan potret bila isinya sama (kartu, menit, tampilan, ukuran).
    private var lastClosed: (png: Data, signature: String)?
    private var dragCardFrame = CGRect.zero
    private var dragID: UUID?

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
        model.onCardDragBegan = { [weak self] id, frame in self?.cardDragBegan(id, frame: frame) }
        model.onCardDrag = { [weak self] id, phase in self?.cardDrag(id, phase) }
    }

    func toggle() { isShown ? hide() : show() }

    #if DEBUG
    func openFlyoutForPreview() {
        menuLogic.click()
        updateFlyout(immediately: true)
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

    /// Shelf keluar dari ikon menu bar (Genie terbalik). Potret diambil dari jendela asli lewat
    /// ScreenCaptureKit (bukan `cacheDisplay`, yang menumpuk semua kartu SwiftUI di satu tempat).
    /// Selama potret diambil, jendela "diparkir" dengan hanya 1 pt tersisa di tepi bawah layar.
    private func signature(frame: CGRect) -> String {
        let ids = model.history.entries.map { $0.id.uuidString }.joined(separator: ",")
        let minute = Int(Date().timeIntervalSince1970 / 60)
        let appearance = NSApp.effectiveAppearance.name.rawValue
        return "\(ids)|\(minute)|\(appearance)|\(Int(frame.width))x\(Int(frame.height))"
    }

    private func openWithGenie(_ panel: MenuPanel, frame: CGRect) {
        guard #available(macOS 14, *) else { return openWithGenieLegacy(panel, frame: frame) }
        // Isi sama dengan penutupan terakhir: mulai Genie sekarang juga (tanpa menunggu potret baru).
        if let cached = lastClosed, cached.signature == signature(frame: frame),
           let source = CGImageSourceCreateWithData(cached.png as CFData, nil),
           let image = CGImageSourceCreateImageAtIndex(source, 0, nil) {
            panel.ignoresMouseEvents = true
            panel.alphaValue = 0.01
            panel.makeKeyAndOrderFront(nil)
            settledSnapshot = image
            snapshotIsFresh = true
            startOpenGenie(panel, frame: frame, snapshot: image)
            return
        }
        panel.ignoresMouseEvents = true
        panel.hasShadow = false
        let bottom = (NSScreen.screens.first { $0.frame.intersects(frame) } ?? NSScreen.main)?.frame.minY ?? 0
        var parked = frame
        parked.origin.y = bottom - frame.height + 1
        panel.alphaValue = 1
        panel.setFrame(parked, display: false)
        panel.makeKeyAndOrderFront(nil)
        let delay: TimeInterval = model.history.entries.isEmpty ? 0.02 : 0.08
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self, weak panel] in
            guard let self, let panel, self.shelf === panel else { return }
            let windowID = CGWindowID(panel.windowNumber)
            let scale = panel.backingScaleFactor
            Task { @MainActor [weak self, weak panel] in
                let captureStart = CACurrentMediaTime()
                let snapshot = await ShelfController.captureWindow(windowID, size: frame.size, scale: scale)
                Self.logger.notice("snapshot(ScreenCaptureKit) ms=\(Int((CACurrentMediaTime() - captureStart) * 1000), privacy: .public)")
                guard let self, let panel, self.shelf === panel else { return }
                panel.setFrame(frame, display: false)
                panel.alphaValue = 0.01
                panel.hasShadow = true
                panel.invalidateShadow()
                guard let snapshot else { return self.reveal(panel, crossfade: false) }
                #if DEBUG
                if let path = ProcessInfo.processInfo.environment["RS_DUMP_SNAPSHOT"],
                   let data = NSBitmapImageRep(cgImage: snapshot).representation(using: .png, properties: [:]) {
                    try? data.write(to: URL(fileURLWithPath: path))
                }
                #endif
                self.settledSnapshot = snapshot
                self.snapshotIsFresh = true
                self.startOpenGenie(panel, frame: frame, snapshot: snapshot)
            }
        }
    }

    /// Pemanasan ScreenCaptureKit (panggilan pertama ±365 ms vs ±95 ms berikutnya). Hanya bila izin sudah ada,
    /// supaya tidak memicu dialog izin.
    static func warmUpCapture() {
        guard #available(macOS 14, *), CGPreflightScreenCaptureAccess() else { return }
        Task.detached(priority: .utility) { _ = try? await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false) }
    }

    private func startOpenGenie(_ panel: MenuPanel, frame: CGRect, snapshot: CGImage) {
        genie.run(snapshot, source: frame, target: GenieGeometry.destination(statusItemFrame: anchor()),
                  reversed: true, keepsOverlay: true) {}
        // Jendela asli mulai muncul sebelum Genie selesai (±75% durasi): gerak mengalir ke jendela
        // tanpa jeda, dan potret dipegang di bawahnya sampai jendela asli penuh.
        DispatchQueue.main.asyncAfter(deadline: .now() + Motion.duration(0.36 * 0.75)) { [weak self, weak panel] in
            guard let self, let panel, self.shelf === panel else { return }
            self.reveal(panel, crossfade: true)
        }
    }

    @available(macOS 14, *)
    private static func captureWindow(_ id: CGWindowID, size: CGSize, scale: CGFloat) async -> CGImage? {
        do {
            let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false)
            guard let window = content.windows.first(where: { $0.windowID == id }) else { logger.error("capture: window not found"); return nil }
            return try await capture(window, size: size, scale: scale)
        } catch {
            logger.error("capture failed: \(String(describing: type(of: error)), privacy: .public)")
            return nil
        }
    }

    @available(macOS 14, *)
    private static func capture(_ window: SCWindow, size: CGSize, scale: CGFloat) async throws -> CGImage? {
        let configuration = SCStreamConfiguration()
        configuration.width = Int(size.width * scale)
        configuration.height = Int(size.height * scale)
        configuration.showsCursor = false
        configuration.scalesToFit = true
        if #available(macOS 14.2, *) { configuration.ignoreShadowsSingleWindow = true }
        let filter = SCContentFilter(desktopIndependentWindow: window)
        return try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: configuration)
    }

    /// macOS 13: tanpa ScreenCaptureKit untuk jendela tunggal; shelf muncul dengan fade biasa.
    private func openWithGenieLegacy(_ panel: MenuPanel, frame: CGRect) {
        panel.alphaValue = 0
        panel.makeKeyAndOrderFront(nil)
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Motion.duration(0.16)
            panel.animator().alphaValue = 1
        } completionHandler: { panel.invalidateShadow() }
    }

    /// Jendela asli muncul cepat di bawah potret Genie, lalu potretnya dipudarkan pelan: tanpa lompatan
    /// dan tanpa dua lapis yang bertabrakan di akhir animasi.
    private func reveal(_ panel: MenuPanel, crossfade: Bool) {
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

    private var visibleArea: CGRect {
        (shelf?.screen ?? NSScreen.main)?.visibleFrame ?? CGRect(x: 0, y: 0, width: 1440, height: 900)
    }

    // MARK: Flyout dan Guide

    private func updateFlyout(immediately: Bool = false) {
        let wanted = menuLogic.isWanted
        let delay = menuLogic.delay
        menuTask?.cancel()
        menuTask = Task { [weak self] in
            if !immediately { try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000)) }
            guard !Task.isCancelled, let self else { return }
            wanted ? self.showFlyout() : self.hideFlyout()
        }
    }

    private func showFlyout() {
        guard let shelf, flyout == nil, !isCollapsed else { return }
        model.setFlyoutOpen(true)
        let panel = MenuPanel()
        panel.onCancel = { [weak self] in self?.hide() }
        let hosting = FirstMouseHostingView(rootView: FlyoutView(model: model))
        panel.contentView = hosting
        let frame = PanelPlacement.sideFrame(size: hosting.fittingSize, beside: shelf.frame,
                                             top: shelf.frame.maxY - 8, visible: visibleArea)
        present(panel, at: frame, slidingFrom: frame.minX >= shelf.frame.maxX ? -8 : 8)
        flyout = panel
    }

    private func hideFlyout() {
        model.setFlyoutOpen(false)
        guideLogic.reset()
        hideGuide()
        guard let panel = flyout else { return }
        flyout = nil
        dismiss(panel)
    }

    private func updateGuide(immediately: Bool = false) {
        let wanted = guideLogic.isWanted
        let delay = guideLogic.delay
        guideTask?.cancel()
        guideTask = Task { [weak self] in
            if !immediately { try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000)) }
            guard !Task.isCancelled, let self else { return }
            wanted ? self.showGuide() : self.hideGuide()
        }
    }

    private func showGuide() {
        guard let flyout, guide == nil else { return }
        model.setGuideOpen(true)
        let panel = MenuPanel()
        panel.onCancel = { [weak self] in self?.hide() }
        let hosting = FirstMouseHostingView(rootView: GuideView(onHover: { [weak self] inside in
            // Berada di Guide juga menahan flyout tetap terbuka.
            self?.guideLogic.flyoutHover(inside)
            self?.menuLogic.flyoutHover(inside)
            self?.updateGuide()
            self?.updateFlyout()
        }))
        panel.contentView = hosting
        let frame = PanelPlacement.sideFrame(size: hosting.fittingSize, beside: flyout.frame,
                                             top: flyout.frame.maxY, visible: visibleArea)
        present(panel, at: frame, slidingFrom: frame.minX >= flyout.frame.maxX ? -8 : 8)
        guide = panel
    }

    private func hideGuide() {
        model.setGuideOpen(false)
        guard let panel = guide else { return }
        guide = nil
        dismiss(panel)
    }

    private func present(_ panel: MenuPanel, at frame: CGRect, slidingFrom offset: CGFloat) {
        panel.alphaValue = 0
        panel.setFrame(frame.offsetBy(dx: Motion.isReduced ? 0 : offset, dy: 0), display: false)
        panel.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Motion.duration(0.16)
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().alphaValue = 1
            panel.animator().setFrame(frame, display: true)
        } completionHandler: { panel.invalidateShadow() }
    }

    private func dismiss(_ panel: MenuPanel) {
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Motion.duration(0.12)
            panel.animator().alphaValue = 0
        } completionHandler: {
            panel.orderOut(nil)
            panel.contentView = nil
        }
    }

    // MARK: Keyboard

    private func handleKey(_ event: NSEvent) -> Bool {
        let flags = event.modifierFlags.intersection([.command, .shift, .option, .control])
        let chars = event.charactersIgnoringModifiers?.lowercased()
        if flags.contains(.command) {
            if chars == "z" {
                flags.contains(.shift) ? model.redo() : model.undo()
                return true
            }
            if chars == "q" { model.actions.quit(); return true }
            return false
        }
        switch event.keyCode {
        case 123: model.move(.previous)
        case 124: model.move(.next)
        case 125, 126:
            if !model.isFlyoutOpen { menuLogic.click(); updateFlyout(immediately: true) }
            model.moveFlyoutSelection(event.keyCode == 125 ? 1 : -1)
        case 36, 76:
            if model.flyoutSelection != nil { activateFlyoutSelection() }
            else if let id = model.selectedID { model.copy(id) }
        case 51, 117:
            if let id = model.selectedID { withAnimation(Motion.spring) { model.delete(id) } }
        case 14: // E
            guard model.flyoutSelection == nil, let id = model.selectedID else { return false }
            model.edit(id)
        default: return false
        }
        return true
    }

    private func activateFlyoutSelection() {
        guard let index = model.flyoutSelection, model.flyoutItems.indices.contains(index) else { return }
        switch model.flyoutItems[index] {
        case .redact: model.actions.redactArea()
        case .recall: model.actions.recall()
        case .buy: model.actions.buy()
        case .enterLicense: model.actions.enterLicense()
        case .login: model.setOpensAtLogin(!model.opensAtLogin)
        case .clearHistory: withAnimation(Motion.spring) { model.clearHistory() }
        case .guide: guideLogic.click(); updateGuide(immediately: true)
        case .about: model.actions.showAbout()
        case .quit: model.actions.quit()
        }
    }

    // MARK: Monitor (klik luar, roda mouse, Space)

    private func installMonitors() {
        let clicks: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        if let global = NSEvent.addGlobalMonitorForEvents(matching: clicks, handler: { [weak self] _ in
            Task { @MainActor in self?.hide() }
        }) { eventMonitors.append(global) }
        if let local = NSEvent.addLocalMonitorForEvents(matching: clicks, handler: { [weak self] event in
            guard let self else { return event }
            let panels: [NSWindow?] = [self.shelf, self.flyout, self.guide]
            let inside = panels.contains { $0 != nil && $0 === event.window }
            // Klik pada ikon menu bar ditangani tombolnya sendiri (toggle).
            let onStatusItem = event.window?.className.contains("StatusBar") == true
            if !inside && !onStatusItem { self.hide() }
            return event
        }) { eventMonitors.append(local) }
        // Roda mouse biasa menggeser shelf ke samping.
        if let wheel = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel, handler: { [weak self] event in
            self?.handleWheel(event) ?? event
        }) { eventMonitors.append(wheel) }
        spaceObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.hide(animated: false) }
        }
    }

    private func removeMonitors() {
        eventMonitors.forEach(NSEvent.removeMonitor)
        eventMonitors = []
        if let spaceObserver { NSWorkspace.shared.notificationCenter.removeObserver(spaceObserver) }
        spaceObserver = nil
    }

    private func handleWheel(_ event: NSEvent) -> NSEvent? {
        guard event.window === shelf, let scrollView,
              let delta = ShelfNavigation.horizontalScroll(deltaX: event.scrollingDeltaX, deltaY: event.scrollingDeltaY,
                                                           precise: event.hasPreciseScrollingDeltas) else { return event }
        let clip = scrollView.contentView
        let maxX = max((scrollView.documentView?.frame.width ?? 0) - clip.bounds.width, 0)
        var origin = clip.bounds.origin
        origin.x = min(max(origin.x + delta, 0), maxX)
        clip.scroll(to: origin)
        scrollView.reflectScrolledClipView(clip)
        return nil
    }

    // MARK: Posisi scroll → fade tepi

    private func observeScroll(in root: NSView) {
        // SwiftUI memasang NSScrollView setelah tata letak pertama.
        DispatchQueue.main.async { [weak self] in
            guard let self, let found = Self.findScrollView(in: root) else { return }
            self.scrollView = found
            found.contentView.postsBoundsChangedNotifications = true
            self.scrollObserver = NotificationCenter.default.addObserver(
                forName: NSView.boundsDidChangeNotification, object: found.contentView, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.updateScrollState() }
            }
            self.updateScrollState()
        }
    }

    /// Isi shelf berubah: potret lama tidak dipakai lagi; potret baru diambil setelah tenang 0,45 dtk.
    private func markSnapshotStale() {
        snapshotIsFresh = false
        refreshTask?.cancel()
        guard #available(macOS 14, *), !Motion.isReduced else { return }
        refreshTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 450_000_000)
            // Jendela masih memudar masuk / drag berlangsung: tunggu (maks ±2 dtk), jangan menyerah.
            var waited = 0
            while !Task.isCancelled, waited < 20,
                  let self, let panel = self.shelf, panel.alphaValue <= 0.99 || self.isDragging || self.isCollapsed {
                try? await Task.sleep(nanoseconds: 100_000_000)
                waited += 1
            }
            guard !Task.isCancelled, let self, let panel = self.shelf, panel.alphaValue > 0.99,
                  !self.isDragging, !self.isCollapsed else { return }
            let frame = panel.frame
            let image = await Self.captureWindow(CGWindowID(panel.windowNumber), size: frame.size, scale: panel.backingScaleFactor)
            guard !Task.isCancelled, self.shelf === panel, let image else { return }
            self.settledSnapshot = image
            self.snapshotIsFresh = true
        }
    }

    private var lastScrollX: CGFloat = 0

    private func updateScrollState() {
        guard let scrollView, let document = scrollView.documentView else { return }
        let clip = scrollView.contentView.bounds
        // Hanya geser nyata yang membuat potret basi (layout awal tidak).
        if abs(clip.minX - lastScrollX) > 0.5 { lastScrollX = clip.minX; markSnapshotStale() }
        model.canScrollLeft = clip.minX > 4
        model.canScrollRight = clip.maxX < document.frame.width - 4
    }

    private static func findScrollView(in view: NSView) -> NSScrollView? {
        if let scroll = view as? NSScrollView { return scroll }
        for sub in view.subviews { if let found = findScrollView(in: sub) { return found } }
        return nil
    }

    // MARK: Drag dari kartu

    private func cardDragBegan(_ id: UUID, frame: CGRect) {
        isDragging = true
        isCollapsed = false
        dragID = id
        dragCardFrame = frame
        // Seluruh shelf yang di-Genie ke ikon menu bar (arah vertikal, bentuk corong paling mulus).
        if Motion.isReduced {
            dragSnapshot = nil
        } else if snapshotIsFresh, let cached = settledSnapshot {
            dragSnapshot = cached
        } else {
            dragSnapshot = shelf.flatMap { $0.snapshot(ofScreenRect: $0.frame, cornerRadius: MenuPanelBackground.cornerRadius) }
        }
        model.setDragging(id)
    }

    private func cardDrag(_ id: UUID, _ phase: DragPhase) {
        switch phase {
        case .began: break
        case .moved(let point):
            guard isDragging, !isCollapsed, let shelf, !shelf.frame.contains(point) else { return }
            collapse(toward: point)
        case .ended(let success):
            isDragging = false
            model.setDragging(nil)
            if success {
                // Ditunda satu putaran: sumber drag masih dipanggil sistem.
                DispatchQueue.main.async { [weak self] in self?.hide(animated: false) }
            } else if isCollapsed {
                dropFailed(at: NSEvent.mouseLocation)
            }
        }
    }

    /// Shelf dan flyout menyingkir supaya tidak menutupi target drop; shelf mengerut ke ikon menu bar.
    private func collapse(toward point: CGPoint) {
        isCollapsed = true
        for panel in [shelf, flyout, guide].compactMap({ $0 }) {
            panel.ignoresMouseEvents = true
            if panel === shelf {
                panel.alphaValue = 0
            } else {
                NSAnimationContext.runAnimationGroup { context in
                    context.duration = Motion.duration(0.12)
                    panel.animator().alphaValue = 0
                }
            }
        }
        if let dragSnapshot, let shelf {
            genie.run(dragSnapshot, source: shelf.frame, target: GenieGeometry.destination(statusItemFrame: anchor()),
                      reversed: false) {}
        }
    }

    /// Drop gagal: shelf keluar lagi dari ikon menu bar lewat Genie terbalik.
    private func dropFailed(at point: CGPoint) {
        let id = dragID
        let restore: () -> Void = { [weak self] in
            guard let self, let shelf = self.shelf else { return }
            self.isCollapsed = false
            if let id { self.model.selectedID = id }
            self.reveal(shelf, crossfade: true)
        }
        if let dragSnapshot, !Motion.isReduced, let shelf {
            onReturnedToIcon?()
            genie.run(dragSnapshot, source: shelf.frame, target: GenieGeometry.destination(statusItemFrame: anchor()),
                      reversed: true, keepsOverlay: true, completion: restore)
        } else {
            restore()
        }
    }
}

extension NSPanel {
    /// Potret sebagian isi jendela (area layar `rect`) dengan sudut membulat, untuk Genie.
    func snapshot(ofScreenRect rect: CGRect, cornerRadius: CGFloat) -> CGImage? {
        let start = CACurrentMediaTime()
        defer {
            Logger(subsystem: "com.redactsnap.app", category: "genie")
                .notice("snapshot(cacheDisplay) ms=\(Int((CACurrentMediaTime() - start) * 1000), privacy: .public)")
        }
        guard let view = contentView else { return nil }
        let local = view.convert(convertFromScreen(rect), from: nil)
        guard let bitmap = view.bitmapImageRepForCachingDisplay(in: local) else { return nil }
        view.cacheDisplay(in: local, to: bitmap)
        guard let content = bitmap.cgImage,
              let context = CGContext(data: nil, width: content.width, height: content.height, bitsPerComponent: 8,
                                      bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        let full = CGRect(x: 0, y: 0, width: content.width, height: content.height)
        let radius = cornerRadius * CGFloat(content.width) / max(local.width, 1)
        context.addPath(CGPath(roundedRect: full, cornerWidth: radius, cornerHeight: radius, transform: nil))
        context.clip()
        context.draw(content, in: full)
        return context.makeImage()
    }
}
