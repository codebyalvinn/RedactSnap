import AppKit
import SwiftUI

/// Kanvas berbasis layer: gambar, kotak OCR, dan bingkai crop. Tanpa `draw(_:)` layar penuh
/// (pelajaran overlay seleksi: `draw` menahan ±151 MB).
final class EditorCanvasView: NSView {
    weak var document: EditorDocument?

    private let shadowLayer = CALayer()
    private let imageLayer = CALayer()
    private var regionLayers: [CAShapeLayer] = []
    private let dimLayer = CAShapeLayer()
    private let cropBorder = CAShapeLayer()
    private var handleLayers: [CALayer] = []
    private let sizeLabel = CATextLayer()

    let itemsLayer = CALayer()
    var annotationLayers: [CAShapeLayer] = []
    let draftLayer = CAShapeLayer()
    let selectionLayer = CAShapeLayer()
    let wordsLayer = CAShapeLayer()
    let pickedLayer = CAShapeLayer()
    var draftRect: CGRect?
    var draftPoints: [CGPoint] = []
    var textAnchor: Int?
    /// Anotasi bentuk (panah, kotak, sorot): dibangun ulang tiap refresh.
    let shapesLayer = CALayer()
    var draftNote: AnnotationKind?
    let loupeLayer = CALayer()
    private let loupeCross = CAShapeLayer()
    let loupeLabel = CATextLayer()
    var lastPickerEvent: NSEvent?

    enum Drag {
        case newCrop(start: CGPoint)
        case resize(CropHandle)
        case move(last: CGPoint)
        case moveItem(last: CGPoint)
        case resizeItem(UUID, CropHandle)
        case newBox(start: CGPoint)
        case newNote(start: CGPoint)
        case stroke
        case text
    }
    var activeDrag: Drag?
    var hoveredRegion: Int?

    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.masksToBounds = true
        shadowLayer.shadowColor = NSColor.black.cgColor
        shadowLayer.shadowOpacity = 0.22
        shadowLayer.shadowRadius = 14
        shadowLayer.shadowOffset = CGSize(width: 0, height: -4)
        imageLayer.cornerRadius = 8
        imageLayer.masksToBounds = true
        imageLayer.magnificationFilter = .nearest
        imageLayer.minificationFilter = .trilinear
        dimLayer.fillRule = .evenOdd
        dimLayer.fillColor = NSColor.black.withAlphaComponent(0.5).cgColor
        cropBorder.fillColor = nil
        cropBorder.strokeColor = NSColor.white.cgColor
        cropBorder.lineWidth = 1.5
        sizeLabel.fontSize = 11
        sizeLabel.alignmentMode = .center
        sizeLabel.contentsScale = 2
        sizeLabel.foregroundColor = NSColor.white.cgColor
        sizeLabel.backgroundColor = NSColor.black.withAlphaComponent(0.6).cgColor
        sizeLabel.cornerRadius = 9
        itemsLayer.masksToBounds = true
        draftLayer.fillColor = nil
        draftLayer.lineCap = .round
        draftLayer.lineJoin = .round
        selectionLayer.fillColor = nil
        selectionLayer.strokeColor = NSColor(red: 0x3C / 255, green: 0x85 / 255, blue: 0xE2 / 255, alpha: 1).cgColor
        selectionLayer.lineWidth = 1.5
        selectionLayer.lineDashPattern = [5, 3]
        wordsLayer.fillColor = NSColor(red: 0x3C / 255, green: 0x85 / 255, blue: 0xE2 / 255, alpha: 0.10).cgColor
        wordsLayer.strokeColor = NSColor(red: 0x3C / 255, green: 0x85 / 255, blue: 0xE2 / 255, alpha: 0.35).cgColor
        wordsLayer.lineWidth = 0.5
        pickedLayer.fillColor = NSColor(red: 0x3C / 255, green: 0x85 / 255, blue: 0xE2 / 255, alpha: 0.38).cgColor
        [shapesLayer, wordsLayer, pickedLayer, selectionLayer, draftLayer].forEach { itemsLayer.addSublayer($0) }
        [shadowLayer, imageLayer, itemsLayer, dimLayer, cropBorder, sizeLabel].forEach { layer?.addSublayer($0) }
        loupeLayer.bounds = CGRect(x: 0, y: 0, width: 117, height: 117)   // 9 piksel × 13
        loupeLayer.magnificationFilter = .nearest
        loupeLayer.cornerRadius = 10
        loupeLayer.masksToBounds = true
        loupeLayer.borderWidth = 2
        loupeLayer.borderColor = NSColor.white.cgColor
        let cross = CGMutablePath()
        cross.addRect(CGRect(x: 52, y: 52, width: 13, height: 13))
        loupeCross.path = cross
        loupeCross.fillColor = nil
        loupeCross.strokeColor = NSColor.black.cgColor
        loupeCross.lineWidth = 1.5
        loupeLayer.addSublayer(loupeCross)
        loupeLabel.fontSize = 12
        loupeLabel.alignmentMode = .center
        loupeLabel.contentsScale = 2
        loupeLabel.foregroundColor = NSColor.white.cgColor
        loupeLabel.backgroundColor = NSColor.black.withAlphaComponent(0.75).cgColor
        loupeLabel.cornerRadius = 9
        loupeLabel.bounds = CGRect(x: 0, y: 0, width: 150, height: 18)
        [loupeLayer, loupeLabel].forEach { $0.isHidden = true; layer?.addSublayer($0) }
        for _ in CropHandle.allCases {
            let handle = CALayer()
            handle.backgroundColor = NSColor.white.cgColor
            handle.borderColor = NSColor.black.withAlphaComponent(0.35).cgColor
            handle.borderWidth = 0.5
            handle.cornerRadius = 2
            layer?.addSublayer(handle)
            handleLayers.append(handle)
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) tidak dipakai") }

    override func layout() {
        super.layout()
        document?.canvasBounds = bounds
        layer?.masksToBounds = true       // gambar yang diperbesar tidak boleh keluar dari kanvas
        refresh()
    }

    // MARK: Tampilan

    var visible: CGRect { document?.visibleRect ?? .zero }
    /// Area gambar di kanvas (`display` milik NSView).
    var displayArea: CGRect { document?.displayRect ?? .zero }

    func refresh() {
        guard let document else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }

        if document.tool != .picker { loupeLayer.isHidden = true; loupeLabel.isHidden = true }
        let display = displayArea
        let visible = visible
        shadowLayer.frame = display
        shadowLayer.isHidden = document.zoom > 1.01
        shadowLayer.shadowPath = CGPath(roundedRect: shadowLayer.bounds, cornerWidth: 8, cornerHeight: 8, transform: nil)
        imageLayer.frame = display
        imageLayer.contents = document.previewImage
        imageLayer.contentsRect = EditorGeometry.normalized(visible, in: document.imageSize)
        imageLayer.backgroundColor = document.previewImage == nil ? NSColor.black.withAlphaComponent(0.08).cgColor : nil
        updateRegions(document, display: display, visible: visible)
        updateItems(document, display: display, visible: visible)
        updateCrop(document, display: display, visible: visible)
        window?.invalidateCursorRects(for: self)
    }

    func updateRegions(_ document: EditorDocument, display: CGRect, visible: CGRect) {
        let regions = document.mode == .live && document.tool == .select ? document.state.autoRegions : []
        while regionLayers.count < regions.count {
            let layer = CAShapeLayer()
            layer.fillColor = nil
            self.layer?.addSublayer(layer)
            regionLayers.append(layer)
        }
        for (index, layer) in regionLayers.enumerated() {
            guard index < regions.count else { layer.isHidden = true; continue }
            let region = regions[index]
            let rect = EditorGeometry.canvasRect(fromImage: region.rect, display: display, visible: visible)
            layer.isHidden = !rect.intersects(display)
            layer.path = CGPath(roundedRect: rect, cornerWidth: 3, cornerHeight: 3, transform: nil)
            layer.strokeColor = (region.isRedacted ? NSColor.systemRed : NSColor.systemGray).cgColor
            layer.lineWidth = hoveredRegion == region.id ? 2.5 : 1.5
            layer.lineDashPattern = region.isRedacted ? nil : [4, 3]
        }
    }

    private func positionHandles(on frame: CGRect) {
        let points: [CropHandle: CGPoint] = [
            .topLeft: CGPoint(x: frame.minX, y: frame.minY), .top: CGPoint(x: frame.midX, y: frame.minY),
            .topRight: CGPoint(x: frame.maxX, y: frame.minY), .right: CGPoint(x: frame.maxX, y: frame.midY),
            .bottomRight: CGPoint(x: frame.maxX, y: frame.maxY), .bottom: CGPoint(x: frame.midX, y: frame.maxY),
            .bottomLeft: CGPoint(x: frame.minX, y: frame.maxY), .left: CGPoint(x: frame.minX, y: frame.midY)
        ]
        for (handle, layer) in zip(CropHandle.allCases, handleLayers) {
            let point = points[handle] ?? .zero
            layer.frame = CGRect(x: point.x - 4, y: point.y - 4, width: 8, height: 8)
        }
    }

    /// Bingkai kanvas kotak sensor yang terpilih (alat Select), atau nil.
    var selectedRedactionFrame: CGRect? {
        guard let document, document.tool == .select, case .redaction(let id)? = document.selection,
              let box = document.state.redactions.first(where: { $0.id == id }) else { return nil }
        return EditorGeometry.canvasRect(fromImage: box.rect, display: displayArea, visible: visible)
    }

    var zoom: CGFloat { EditorGeometry.factor(visible: visible, display: displayArea) }

    /// Titik gambar → koordinat di dalam `itemsLayer` (berpusat di pojok kiri-atas tampilan).
    func local(_ point: CGPoint, display: CGRect, visible: CGRect) -> CGPoint {
        let p = EditorGeometry.canvasPoint(fromImage: point, display: display, visible: visible)
        return CGPoint(x: p.x - display.minX, y: p.y - display.minY)
    }

    func updateCrop(_ document: EditorDocument, display: CGRect, visible: CGRect) {
        let draft = document.cropDraft
        let active = document.tool == .crop && draft != nil
        [dimLayer, cropBorder, sizeLabel].forEach { $0.isHidden = !active }
        if !active { handleLayers.forEach { $0.isHidden = !(selectedRedactionFrame != nil) } }
        else { handleLayers.forEach { $0.isHidden = false } }
        guard active, let draft else {
            if let frame = selectedRedactionFrame { positionHandles(on: frame) }
            return
        }
        let frame = EditorGeometry.canvasRect(fromImage: draft, display: display, visible: visible)
        let outer = CGMutablePath()
        outer.addRect(display)
        outer.addRect(frame)
        dimLayer.path = outer
        cropBorder.path = CGPath(rect: frame, transform: nil)
        positionHandles(on: frame)
        sizeLabel.string = "\(Int(draft.width.rounded())) × \(Int(draft.height.rounded())) px"
        let labelSize = CGSize(width: 92, height: 18)
        sizeLabel.frame = CGRect(x: min(frame.maxX - labelSize.width - 6, bounds.maxX - labelSize.width - 4),
                                 y: min(frame.maxY - labelSize.height - 6, bounds.maxY - labelSize.height - 4),
                                 width: labelSize.width, height: labelSize.height)
    }

    // MARK: Kursor

    override func resetCursorRects() {
        guard let document else { return }
        let cursor: NSCursor = document.tool.isTextTool ? .iBeam : (document.tool == .crop || document.tool == .picker || document.tool.drawsOnCanvas ? .crosshair : .arrow)
        addCursorRect(bounds, cursor: cursor)
        guard document.tool == .select, document.mode == .live else { return }
        for region in document.state.autoRegions {
            let rect = EditorGeometry.canvasRect(fromImage: region.rect, display: displayArea, visible: visible)
            addCursorRect(rect.intersection(displayArea), cursor: .pointingHand)
        }
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseMoved, .mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect],
                                       owner: self, userInfo: nil))
    }
}
