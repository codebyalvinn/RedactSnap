import AppKit
import ImageIO
import os
import ScreenCaptureKit

/// Membuka shelf lewat Genie terbalik, dan potret jendela untuknya.
extension ShelfController {
    /// Shelf keluar dari ikon menu bar (Genie terbalik). Potret diambil dari jendela asli lewat
    /// ScreenCaptureKit (bukan `cacheDisplay`, yang menumpuk semua kartu SwiftUI di satu tempat).
    /// Selama potret diambil, jendela "diparkir" dengan hanya 1 pt tersisa di tepi bawah layar.
    func signature(frame: CGRect) -> String {
        let ids = model.history.entries.map { $0.id.uuidString }.joined(separator: ",")
        let minute = Int(Date().timeIntervalSince1970 / 60)
        let appearance = NSApp.effectiveAppearance.name.rawValue
        return "\(ids)|\(minute)|\(appearance)|\(Int(frame.width))x\(Int(frame.height))"
    }

    func openWithGenie(_ panel: MenuPanel, frame: CGRect) {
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
    static func captureWindow(_ id: CGWindowID, size: CGSize, scale: CGFloat) async -> CGImage? {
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
}
