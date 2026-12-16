import AppKit

/// Lup color picker, zoom, dan geser.
extension EditorCanvasView {
    /// Pipet: lup 9×9 piksel + teks warna di dekat kursor.
    func updateLoupe(_ event: NSEvent?) {
        guard let document, document.tool == .picker, let event else {
            loupeLayer.isHidden = true; loupeLabel.isHidden = true
            return
        }
        lastPickerEvent = event
        let canvas = convert(event.locationInWindow, from: nil)
        let point = displayArea.contains(canvas) ? imagePoint(event) : nil
        guard let image = document.loupe(at: point), let color = document.hoverColor else {
            loupeLayer.isHidden = true; loupeLabel.isHidden = true
            return
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        loupeLayer.contents = image
        loupeLabel.string = "\(color.hex)   \(color.rgbText.dropFirst(4).dropLast())"
        let origin = EditorGeometry.loupeOrigin(cursor: canvas, side: 117, label: 24, in: bounds)
        loupeLayer.position = CGPoint(x: origin.x + 58.5, y: origin.y + 58.5)
        loupeLabel.position = CGPoint(x: origin.x + 58.5, y: origin.y + 117 + 14)
        loupeLayer.isHidden = false; loupeLabel.isHidden = false
        CATransaction.commit()
    }

    // MARK: Zoom dan geser

    private func canvasPoint(_ event: NSEvent) -> CGPoint { convert(event.locationInWindow, from: nil) }

    /// Cubit di trackpad: zoom di sekitar kursor.
    override func magnify(with event: NSEvent) {
        guard let document else { return }
        document.setZoom(document.zoom * (1 + event.magnification), anchor: canvasPoint(event))
        updateLoupe(lastPickerEvent)
    }

    /// Geser dua jari / roda mouse = geser gambar (saat diperbesar); ⌘/⌥/⌃ + gulir = zoom di sekitar kursor.
    override func scrollWheel(with event: NSEvent) {
        guard let document else { return }
        let zoomModifiers: NSEvent.ModifierFlags = [.command, .option, .control]
        if !event.modifierFlags.intersection(zoomModifiers).isEmpty {
            let delta = event.hasPreciseScrollingDeltas ? event.scrollingDeltaY / 120 : event.scrollingDeltaY / 12
            document.setZoom(document.zoom * pow(1.25, delta), anchor: canvasPoint(event))
        } else {
            let scale: CGFloat = event.hasPreciseScrollingDeltas ? 1 : 12
            // Roda mouse biasa: Shift = horizontal.
            var dx = event.scrollingDeltaX * scale, dy = event.scrollingDeltaY * scale
            if !event.hasPreciseScrollingDeltas, event.modifierFlags.contains(.shift), dx == 0 { dx = dy; dy = 0 }
            document.panBy(CGSize(width: dx, height: dy))
        }
        updateLoupe(lastPickerEvent)
    }
}
