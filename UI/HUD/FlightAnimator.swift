import AppKit

/// Transisi "shared element": hasil redaksi terbang dari area seleksi ke pratinjau HUD.
@MainActor
final class FlightAnimator {
    private var window: TransientOverlayWindow?

    /// `image` harus gambar yang SUDAH disensor.
    func fly(_ image: CGImage, from source: CGRect, to target: CGRect, completion: @escaping () -> Void) {
        cancel()
        let bounds = source.union(target).insetBy(dx: -30, dy: -30)
        let window = TransientOverlayWindow(frame: bounds)
        let start = source.offsetBy(dx: -bounds.minX, dy: -bounds.minY)
        let end = target.offsetBy(dx: -bounds.minX, dy: -bounds.minY)

        // Bayangan di layer luar; gambar di layer dalam agar sudutnya membulat.
        let layer = CALayer()
        layer.frame = end
        layer.shadowOpacity = 0.35
        layer.shadowRadius = 14
        layer.shadowOffset = CGSize(width: 0, height: -6)
        let picture = CALayer()
        picture.contents = image
        picture.frame = CGRect(origin: .zero, size: end.size)
        picture.cornerRadius = HUDLayout.previewCornerRadius
        picture.masksToBounds = true
        layer.addSublayer(picture)
        window.canvas.addSublayer(layer)
        window.orderFrontRegardless()
        self.window = window

        let duration = Motion.duration(0.46)
        CATransaction.begin()
        CATransaction.setCompletionBlock { [weak self, weak window] in
            completion()
            guard let window, self?.window === window else { return }
            self?.cancel()
        }
        Self.spring(layer, "position", from: CGPoint(x: start.midX, y: start.midY),
                    to: CGPoint(x: end.midX, y: end.midY), duration: duration)
        Self.spring(layer, "bounds.size", from: start.size, to: end.size, duration: duration)
        Self.spring(picture, "position", from: CGPoint(x: start.width / 2, y: start.height / 2),
                    to: CGPoint(x: end.width / 2, y: end.height / 2), duration: duration)
        Self.spring(picture, "bounds.size", from: start.size, to: end.size, duration: duration)
        CATransaction.commit()
    }

    /// Pegas nyaris tanpa pantulan, agar gambar tidak melewati jendela tujuan.
    private static func spring(_ layer: CALayer, _ keyPath: String, from: Any, to: Any, duration: TimeInterval) {
        let animation = CASpringAnimation(keyPath: keyPath)
        animation.fromValue = from
        animation.toValue = to
        animation.damping = 30
        animation.stiffness = 240
        animation.duration = animation.settlingDuration
        animation.speed = Float(animation.settlingDuration / duration)
        layer.add(animation, forKey: keyPath)
    }

    func cancel() {
        window?.discard()
        window = nil
    }
}
