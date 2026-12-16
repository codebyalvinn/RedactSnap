import AppKit
import SwiftUI

/// Panel mengambang yang tidak mencuri fokus. `dismiss()` melepas seluruh buffer gambar.
final class QuickHUDPanel: NSPanel {
    private static let margin: CGFloat = 20
    private static let slide: CGFloat = 8
    private static let duration: TimeInterval = 0.18

    /// Reduce Motion: hanya fade, tanpa gerakan.
    private static var slideOffset: CGFloat {
        Motion.isReduced ? 0 : -slide
    }

    /// Pojok kanan-bawah tempat HUD menempel. NSHostingView bisa mengubah ukuran jendela sendiri saat isi berubah
    /// (dengan sudut kiri-atas tetap, jadi tumbuh ke kanan-bawah); `refit` selalu kembali ke titik ini.
    private var anchor = CGPoint.zero

    init() {
        super.init(
            contentRect: .zero,
            styleMask: [.nonactivatingPanel, .borderless, .fullSizeContentView],
            backing: .buffered,
            defer: true
        )
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        backgroundColor = .clear
        isOpaque = false
        hasShadow = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        animationBehavior = .none
        // Jendela diubah ukurannya oleh isi SwiftUI (kiri-atas tetap): kembalikan ke pojok kanan-bawah seketika.
        NotificationCenter.default.addObserver(forName: NSWindow.didResizeNotification, object: self, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.reanchor() }
        }
    }

    private var isRefitting = false

    private func reanchor() {
        guard anchor != .zero, !isRefitting, isVisible else { return }
        let origin = CGPoint(x: anchor.x - frame.width, y: anchor.y)
        guard abs(origin.x - frame.minX) > 0.5 || abs(origin.y - frame.minY) > 0.5 else { return }
        setFrameOrigin(origin)
    }

    /// Pojok kanan bawah layar yang memuat kursor. Mengembalikan letak pratinjau di layar.
    @discardableResult
    func show(model: HUDModel, animatesSlide: Bool, onClose: @escaping () -> Void,
              onEdit: @escaping () -> Void = {},
              onHover: @escaping (Bool) -> Void, onDrag: @escaping (DragPhase) -> Void) -> CGRect? {
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { $0.frame.contains(mouse) } ?? NSScreen.main
        guard let area = screen?.visibleFrame else { return nil }
        // Sisakan ruang untuk header, petunjuk, dan margin di layar pendek.
        let availableHeight = max(area.height - 120, 100)

        let content = HUDContentView(model: model, availableHeight: availableHeight,
                                     onClose: onClose, onEdit: onEdit, onDrag: onDrag)
        let hosting = FirstMouseHostingView(rootView: content)
        hosting.hoverTracker.onChange = onHover
        contentView = hosting

        let size = hosting.fittingSize
        let target = NSRect(x: area.maxX - size.width - Self.margin, y: area.minY + Self.margin,
                            width: size.width, height: size.height)
        setHidden(false)
        anchor = CGPoint(x: target.maxX, y: target.minY)
        let preview = model.image.map {
            HUDLayout.previewFrame(in: target, preview: HUDLayout.previewSize(
                pixels: CGSize(width: $0.width, height: $0.height), availableHeight: availableHeight,
                expanded: model.isExpanded))
        }

        guard !isVisible else {
            setFrame(target, display: true)
            invalidateShadow()
            return preview
        }
        alphaValue = 0
        setFrame(target.offsetBy(dx: 0, dy: animatesSlide ? Self.slideOffset : 0), display: true)
        orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Motion.duration(Self.duration)
            animator().alphaValue = 1
            animator().setFrame(target, display: true)
        } completionHandler: { [weak self] in
            // Bayangan dihitung ulang mengikuti sudut membulat.
            self?.invalidateShadow()
        }
        return preview
    }

    /// Ukuran isi berubah (ringkas ↔ penuh): jendela mengikuti, tetap menempel di pojok kanan-bawah.
    func refit(animated: Bool) {
        guard let hosting = contentView else { return }
        hosting.layoutSubtreeIfNeeded()
        let size = hosting.fittingSize
        var target = NSRect(x: anchor.x - size.width, y: anchor.y, width: size.width, height: size.height)
        // Tidak pernah keluar dari area layar yang terlihat.
        if let area = (screen ?? NSScreen.main)?.visibleFrame {
            target.origin.x = min(max(target.origin.x, area.minX), area.maxX - target.width)
            target.origin.y = min(max(target.origin.y, area.minY), area.maxY - target.height)
        }
        guard target != frame else { return }
        isRefitting = true
        defer { if !(animated && !Motion.isReduced) { isRefitting = false } }
        if animated, !Motion.isReduced {
            NSAnimationContext.runAnimationGroup({ context in
                context.duration = 0.16
                context.timingFunction = CAMediaTimingFunction(name: .easeOut)
                animator().setFrame(target, display: true)
            }, completionHandler: { [weak self] in self?.isRefitting = false; self?.invalidateShadow() })
        } else {
            setFrame(target, display: true)
            invalidateShadow()
        }
    }

    /// Disembunyikan selama drag-out tanpa ditutup, agar sumber drag tetap hidup.
    func setHidden(_ hidden: Bool) {
        ignoresMouseEvents = hidden
        alphaValue = hidden ? 0 : 1
    }

    /// Potret isi jendela untuk efek Genie (material kaca diganti warna solid).
    func snapshot() -> CGImage? {
        guard let view = contentView, let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) else {
            return nil
        }
        view.cacheDisplay(in: view.bounds, to: bitmap)
        guard let content = bitmap.cgImage,
              let context = CGContext(data: nil, width: content.width, height: content.height,
                                      bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        let rect = CGRect(x: 0, y: 0, width: content.width, height: content.height)
        let radius = HUDLayout.cornerRadius * CGFloat(content.width) / max(view.bounds.width, 1)
        effectiveAppearance.performAsCurrentDrawingAppearance {
            context.setFillColor(NSColor.windowBackgroundColor.cgColor)
        }
        context.addPath(CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil))
        context.fillPath()
        context.draw(content, in: rect)
        return context.makeImage()
    }

    func dismiss(animated: Bool) {
        guard animated else {
            release()
            return
        }
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = Motion.duration(Self.duration)
            animator().alphaValue = 0
            animator().setFrame(frame.offsetBy(dx: 0, dy: Self.slideOffset), display: true)
        }, completionHandler: { [self] in
            release()
        })
    }

    private func release() {
        orderOut(nil)
        contentView = nil
        close()
    }
}
