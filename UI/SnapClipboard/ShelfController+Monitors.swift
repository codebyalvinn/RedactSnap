import AppKit

/// Klik di luar, roda mouse, pindah Space, dan posisi scroll.
extension ShelfController {
    // MARK: Monitor (klik luar, roda mouse, Space)

    func installMonitors() {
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

    func removeMonitors() {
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

    func observeScroll(in root: NSView) {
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
    func markSnapshotStale() {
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

    func updateScrollState() {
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
}
