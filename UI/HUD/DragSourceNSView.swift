import AppKit

final class DragSourceNSView: NSView, NSDraggingSource {
    /// Gerakan sekecil ini masih dianggap klik.
    private static let dragThreshold: CGFloat = 4

    var onClick: (CGPoint) -> Void = { _ in }
    var onHover: (CGPoint?) -> Void = { _ in }
    var dragContent: () -> (png: Data, preview: CGImage)? = { nil }
    var onDrag: (DragPhase) -> Void = { _ in }
    var onBegan: (CGRect) -> Void = { _ in }

    private var mouseDownPoint: CGPoint?
    /// Gambar drag dikecilkan begitu keluar jendela agar tidak menutupi tujuan.
    private var thumbnail: CGImage?
    private var hoverArea: NSTrackingArea?

    // Koordinat sama dengan SwiftUI (asal kiri atas).
    override var isFlipped: Bool { true }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let hoverArea {
            removeTrackingArea(hoverArea)
        }
        let area = NSTrackingArea(
            rect: .zero,
            options: [.activeAlways, .inVisibleRect, .mouseMoved, .mouseEnteredAndExited],
            owner: self
        )
        addTrackingArea(area)
        hoverArea = area
    }

    override func mouseEntered(with event: NSEvent) {
        onHover(point(of: event))
    }

    override func mouseMoved(with event: NSEvent) {
        onHover(point(of: event))
    }

    override func mouseExited(with event: NSEvent) {
        onHover(nil)
    }

    override func mouseDown(with event: NSEvent) {
        mouseDownPoint = point(of: event)
    }

    override func mouseDragged(with event: NSEvent) {
        guard let start = mouseDownPoint else { return }
        let current = point(of: event)
        guard hypot(current.x - start.x, current.y - start.y) >= Self.dragThreshold else { return }
        // Sekali diseret, gerakan ini tidak lagi dihitung sebagai klik.
        mouseDownPoint = nil
        beginDrag(with: event)
    }

    override func mouseUp(with event: NSEvent) {
        guard mouseDownPoint != nil else { return }
        mouseDownPoint = nil
        onClick(point(of: event))
    }

    func draggingSession(_ session: NSDraggingSession,
                         sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation {
        context == .outsideApplication ? .copy : []
    }

    func draggingSession(_ session: NSDraggingSession, movedTo screenPoint: NSPoint) {
        if let window, !window.frame.contains(screenPoint), let thumbnail {
            shrink(session, image: thumbnail, at: window.convertPoint(fromScreen: screenPoint))
            self.thumbnail = nil
        }
        onDrag(.moved(screenPoint))
    }

    func draggingSession(_ session: NSDraggingSession, endedAt screenPoint: NSPoint,
                         operation: NSDragOperation) {
        thumbnail = nil
        onDrag(.ended(success: !operation.isEmpty))
    }

    private func shrink(_ session: NSDraggingSession, image: CGImage, at windowPoint: NSPoint) {
        let factor = min(150 / max(bounds.width, bounds.height), 1)
        let size = CGSize(width: bounds.width * factor, height: bounds.height * factor)
        let center = convert(windowPoint, from: nil)
        let frame = CGRect(x: center.x - size.width / 2, y: center.y - size.height / 2,
                           width: size.width, height: size.height)
        session.enumerateDraggingItems(options: [], for: self, classes: [NSPasteboardItem.self],
                                       searchOptions: [:]) { item, _, _ in
            item.setDraggingFrame(frame, contents: NSImage(cgImage: image, size: size))
        }
    }

    private func beginDrag(with event: NSEvent) {
        guard let content = dragContent() else { return }
        let item = NSPasteboardItem()
        item.setData(content.png, forType: .png)
        if let url = DragFileStore().write(content.png) {
            item.setString(url.absoluteString, forType: .fileURL)
        }
        let draggingItem = NSDraggingItem(pasteboardWriter: item)
        draggingItem.setDraggingFrame(bounds, contents: NSImage(cgImage: content.preview, size: bounds.size))
        thumbnail = content.preview
        if let window { onBegan(window.convertToScreen(convert(bounds, to: nil))) }
        onDrag(.began)
        beginDraggingSession(with: [draggingItem], event: event, source: self)
    }

    private func point(of event: NSEvent) -> CGPoint {
        convert(event.locationInWindow, from: nil)
    }
}
