import AppKit
import SwiftUI

/// Panel mengambang yang tidak mencuri fokus. `dismiss()` melepas seluruh buffer gambar.
final class QuickHUDPanel: NSPanel {
    private static let margin: CGFloat = 20
    private static let slide: CGFloat = 8
    private static let duration: TimeInterval = 0.18

    /// Reduce Motion: hanya fade, tanpa gerakan.
    private static var slideOffset: CGFloat {
        let reduce = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
            || AccessibilityOverrides.reduceMotion
        return reduce ? 0 : -slide
    }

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
    }

    /// Pojok kanan bawah layar yang memuat kursor; fade + slide saat pertama muncul.
    func show(model: HUDModel, onClose: @escaping () -> Void, onHover: @escaping (Bool) -> Void,
              onDragChanged: @escaping (Bool) -> Void) {
        let content = HUDContentView(model: model, onClose: onClose, onDragChanged: onDragChanged)
        let hosting = FirstMouseHostingView(rootView: content)
        hosting.hoverTracker.onChange = onHover
        contentView = hosting

        let size = hosting.fittingSize
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { $0.frame.contains(mouse) } ?? NSScreen.main
        guard let area = screen?.visibleFrame else { return }
        let target = NSRect(x: area.maxX - size.width - Self.margin, y: area.minY + Self.margin,
                            width: size.width, height: size.height)

        guard !isVisible else {
            setFrame(target, display: true)
            invalidateShadow()
            return
        }
        alphaValue = 0
        setFrame(target.offsetBy(dx: 0, dy: Self.slideOffset), display: true)
        orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Self.duration
            animator().alphaValue = 1
            animator().setFrame(target, display: true)
        } completionHandler: { [weak self] in
            // Bayangan dihitung ulang mengikuti sudut membulat.
            self?.invalidateShadow()
        }
    }

    func dismiss(animated: Bool) {
        guard animated else {
            release()
            return
        }
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = Self.duration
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
