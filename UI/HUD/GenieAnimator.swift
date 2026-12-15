import AppKit
import os

/// Menjalankan efek Genie pada potret jendela HUD.
@MainActor
final class GenieAnimator {
    private static let slices = 60
    private static let frames = 30
    private var window: TransientOverlayWindow?
    private static let signposter = OSSignposter(subsystem: "com.redactsnap.app", category: "genie")
    private static let logger = Logger(subsystem: "com.redactsnap.app", category: "genie")
    private var stallTimer: Timer?

    /// `reversed`: keluar lagi dari titik itu (drop gagal).
    /// `keepsOverlay`: potret tetap di layar setelah selesai (untuk dipudarkan lewat `fadeOut`), supaya
    /// pergantian ke jendela asli tidak terlihat sebagai dua lapis yang bertabrakan.
    func run(_ snapshot: CGImage, source: CGRect, target: CGPoint, reversed: Bool, keepsOverlay: Bool = false,
             completion: @escaping () -> Void) {
        cancel()
        let prepStart = CACurrentMediaTime()
        let prepState = Self.signposter.beginInterval("prepare")
        let bounds = source.union(CGRect(origin: target, size: .zero)).insetBy(dx: -10, dy: -10)
        let window = TransientOverlayWindow(frame: bounds)
        let local = source.offsetBy(dx: -bounds.minX, dy: -bounds.minY)
        let point = CGPoint(x: target.x - bounds.minX, y: target.y - bounds.minY)
        let horizontal = GenieGeometry.isHorizontalMotion(from: local, to: point)
        let count = Self.slices

        CATransaction.begin()
        CATransaction.setCompletionBlock { [weak self, weak window] in
            completion()
            guard !keepsOverlay, let window, self?.window === window else { return }
            self?.cancel()
        }
        for index in 0..<count {
            let layer = CALayer()
            layer.contents = snapshot
            let fraction = 1 / CGFloat(count)
            // `contentsRect` di macOS berasal dari kiri bawah, searah koordinat layer.
            layer.contentsRect = horizontal
                ? CGRect(x: CGFloat(index) * fraction, y: 0, width: fraction, height: 1)
                : CGRect(x: 0, y: CGFloat(index) * fraction, width: 1, height: fraction)
            var steps = (0...Self.frames).map { frame in
                GenieGeometry.slice(index, of: count, source: local, target: point,
                                    progress: CGFloat(frame) / CGFloat(Self.frames))
            }
            if reversed {
                steps.reverse()
            }
            // Sedikit tumpang tindih agar tidak ada garis di antara irisan.
            let frames = steps.map { $0.insetBy(dx: horizontal ? -0.5 : 0, dy: horizontal ? 0 : -0.5) }
            layer.frame = frames[frames.count - 1]
            window.canvas.addSublayer(layer)

            let position = CAKeyframeAnimation(keyPath: "position")
            position.values = frames.map { NSValue(point: CGPoint(x: $0.midX, y: $0.midY)) }
            let size = CAKeyframeAnimation(keyPath: "bounds.size")
            size.values = frames.map { NSValue(size: $0.size) }
            for animation in [position, size] {
                animation.duration = Motion.duration(0.36)
                layer.add(animation, forKey: animation.keyPath)
            }
        }
        if !reversed {
            window.canvas.sublayers?.forEach { $0.opacity = 0 }
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [1, 1, 0]
            fade.keyTimes = [0, 0.8, 1]
            fade.duration = Motion.duration(0.36)
            window.canvas.sublayers?.forEach { $0.add(fade, forKey: "opacity") }
        }
        window.orderFrontRegardless()
        self.window = window
        CATransaction.commit()
        Self.signposter.endInterval("prepare", prepState)
        Self.logger.notice("prepare ms=\(Int((CACurrentMediaTime() - prepStart) * 1000), privacy: .public) slices=\(count, privacy: .public) reversed=\(reversed ? 1 : 0, privacy: .public)")
        monitorStalls()
    }

    /// Mengukur jeda terpanjang antar-tick main thread selama animasi (jeda > 33 ms = frame terlewat).
    private func monitorStalls() {
        stallTimer?.invalidate()
        var last = CACurrentMediaTime()
        var longest = 0.0, over33 = 0
        let end = last + Motion.duration(0.5)
        stallTimer = Timer.scheduledTimer(withTimeInterval: 0.004, repeats: true) { [weak self] timer in
            let now = CACurrentMediaTime()
            let gap = now - last
            last = now
            longest = max(longest, gap)
            if gap > 0.033 { over33 += 1 }
            if now > end {
                timer.invalidate()
                self?.stallTimer = nil
                Self.logger.notice("main-thread longest gap ms=\(Int(longest * 1000), privacy: .public) gapsOver33=\(over33, privacy: .public)")
            }
        }
    }

    /// Memudarkan potret yang ditahan (`keepsOverlay`), lalu melepasnya.
    func fadeOut(duration: TimeInterval) {
        guard let window else { return }
        guard duration > 0 else { return cancel() }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = duration
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            window.animator().alphaValue = 0
        } completionHandler: { [weak self, weak window] in
            MainActor.assumeIsolated {
                guard let window, self?.window === window else { return }
                self?.cancel()
            }
        }
    }

    func cancel() {
        window?.discard()
        window = nil
    }
}
