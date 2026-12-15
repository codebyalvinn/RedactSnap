import AppKit
import Carbon.HIToolbox

/// Dim 25%, crosshair, persegi terang, dan label W×H untuk satu layar.
///
/// Sengaja memakai `CALayer`, bukan `draw(_:)`: menggambar sendiri mengalokasikan bitmap
/// seukuran layar Retina (±20 MB per buffer) yang membuat RAM idle melewati anggaran.
final class SelectionView: NSView {
    /// Persegi dalam koordinat view; `nil` berarti batal.
    var onFinish: ((CGRect?) -> Void)?

    /// Area terang yang sedang diseret.
    var selection: CGRect? {
        didSet { updateLayers() }
    }

    private var startPoint: CGPoint?
    private let dimLayer = CAShapeLayer()
    private let labelLayer = CALayer()
    private let textLayer = CATextLayer()
    private let labelFont = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium)

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true

        dimLayer.fillColor = NSColor.black.withAlphaComponent(0.25).cgColor
        dimLayer.fillRule = .evenOdd

        labelLayer.backgroundColor = NSColor.black.withAlphaComponent(0.75).cgColor
        labelLayer.cornerRadius = 9

        textLayer.font = labelFont
        textLayer.fontSize = labelFont.pointSize
        textLayer.foregroundColor = NSColor.white.cgColor
        textLayer.alignmentMode = .center

        layer?.addSublayer(dimLayer)
        layer?.addSublayer(labelLayer)
        labelLayer.addSublayer(textLayer)
        updateLayers()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("SelectionView hanya dibuat lewat kode")
    }

    override var acceptsFirstResponder: Bool { true }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window != nil, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            let fade = CABasicAnimation(keyPath: "opacity")
            fade.fromValue = 0
            fade.duration = 0.14
            dimLayer.add(fade, forKey: "fadeIn")
        }
        textLayer.contentsScale = window?.backingScaleFactor ?? 2
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(
            rect: .zero,
            options: [.activeAlways, .inVisibleRect, .cursorUpdate, .mouseMoved],
            owner: self
        ))
    }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .crosshair)
    }

    override func cursorUpdate(with event: NSEvent) {
        NSCursor.crosshair.set()
    }

    override func mouseMoved(with event: NSEvent) {
        NSCursor.crosshair.set()
    }

    override func mouseDown(with event: NSEvent) {
        NSCursor.crosshair.set()
        startPoint = convert(event.locationInWindow, from: nil)
        selection = nil
    }

    override func mouseDragged(with event: NSEvent) {
        NSCursor.crosshair.set()
        guard let startPoint else { return }
        let point = convert(event.locationInWindow, from: nil)
        selection = SelectionGeometry.rect(from: startPoint, to: point, in: bounds)
    }

    override func mouseUp(with event: NSEvent) {
        guard let startPoint else { return }
        let point = convert(event.locationInWindow, from: nil)
        let rect = SelectionGeometry.rect(from: startPoint, to: point, in: bounds)
        onFinish?(SelectionGeometry.isLargeEnough(rect) ? rect : nil)
    }

    override func rightMouseDown(with event: NSEvent) {
        onFinish?(nil)
    }

    override func keyDown(with event: NSEvent) {
        if Int(event.keyCode) == kVK_Escape {
            onFinish?(nil)
        }
    }

    private func updateLayers() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }

        let path = CGMutablePath()
        path.addRect(bounds)
        if let selection {
            path.addRect(selection)
        }
        dimLayer.frame = bounds
        dimLayer.path = path

        guard let selection else {
            labelLayer.isHidden = true
            return
        }
        let text = "\(Int(selection.width.rounded())) × \(Int(selection.height.rounded()))"
        let textSize = (text as NSString).size(withAttributes: [.font: labelFont])
        let size = CGSize(width: ceil(textSize.width) + 12, height: ceil(textSize.height) + 6)
        labelLayer.isHidden = false
        labelLayer.frame = CGRect(
            origin: SelectionGeometry.labelOrigin(size: size, selection: selection, bounds: bounds),
            size: size
        )
        textLayer.frame = CGRect(x: 0, y: 3, width: size.width, height: ceil(textSize.height))
        textLayer.string = text
    }
}
