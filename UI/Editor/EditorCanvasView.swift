import AppKit
import SwiftUI

/// Kanvas berbasis layer: gambar, kotak OCR, dan bingkai crop. Tanpa `draw(_:)` layar penuh
/// (pelajaran overlay seleksi: `draw` menahan ±151 MB).
final class EditorCanvasView: NSView, NSTextFieldDelegate {
    weak var document: EditorDocument?

    private let shadowLayer = CALayer()
    private let imageLayer = CALayer()
    private var regionLayers: [CAShapeLayer] = []
    private let dimLayer = CAShapeLayer()
    private let cropBorder = CAShapeLayer()
    private var handleLayers: [CALayer] = []
    private let sizeLabel = CATextLayer()

    private let itemsLayer = CALayer()
    private var annotationLayers: [CAShapeLayer] = []
    private let draftLayer = CAShapeLayer()
    private let selectionLayer = CAShapeLayer()
    private let wordsLayer = CAShapeLayer()
    private let pickedLayer = CAShapeLayer()
    private var draftRect: CGRect?
    private var draftPoints: [CGPoint] = []
    private var textAnchor: Int?
    /// Anotasi bentuk (panah, kotak, sorot, teks, nomor): dibangun ulang tiap refresh.
    private let shapesLayer = CALayer()
    private var draftNote: AnnotationKind?
    private var noteStart: CGPoint?
    private var noteField: NSTextField?
    private var noteFieldOrigin = CGPoint.zero
    private let loupeLayer = CALayer()
    private let loupeCross = CAShapeLayer()
    private let loupeLabel = CATextLayer()
    private var lastPickerEvent: NSEvent?

    private enum Drag {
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
    private var drag: Drag?
    private var hoveredRegion: Int?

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

    private var visible: CGRect { document?.visibleRect ?? .zero }
    private var display: CGRect { document?.displayRect ?? .zero }

    func refresh() {
        guard let document else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }

        if document.tool != .picker { loupeLayer.isHidden = true; loupeLabel.isHidden = true }
        let display = display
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

    private func updateRegions(_ document: EditorDocument, display: CGRect, visible: CGRect) {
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
    private var selectedRedactionFrame: CGRect? {
        guard let document, document.tool == .select, case .redaction(let id)? = document.selection,
              let box = document.state.redactions.first(where: { $0.id == id }) else { return nil }
        return EditorGeometry.canvasRect(fromImage: box.rect, display: display, visible: visible)
    }

    private var zoom: CGFloat { EditorGeometry.factor(visible: visible, display: display) }

    /// Titik gambar → koordinat di dalam `itemsLayer` (berpusat di pojok kiri-atas tampilan).
    private func local(_ point: CGPoint, display: CGRect, visible: CGRect) -> CGPoint {
        let p = EditorGeometry.canvasPoint(fromImage: point, display: display, visible: visible)
        return CGPoint(x: p.x - display.minX, y: p.y - display.minY)
    }

    private func updateItems(_ document: EditorDocument, display: CGRect, visible: CGRect) {
        itemsLayer.frame = display
        let f = EditorGeometry.factor(visible: visible, display: display)
        let notes = document.state.annotations.filter { if case .pen = $0.kind { return true }; if case .marker = $0.kind { return true }; return false }
        while annotationLayers.count < notes.count {
            let layer = CAShapeLayer()
            layer.fillColor = nil
            layer.lineCap = .round
            layer.lineJoin = .round
            itemsLayer.insertSublayer(layer, at: 0)
            annotationLayers.append(layer)
        }
        for (index, layer) in annotationLayers.enumerated() {
            guard index < notes.count else { layer.isHidden = true; continue }
            layer.isHidden = false
            switch notes[index].kind {
            case .pen(let points, let width):
                style(layer, points: points, width: width, colorIndex: notes[index].colorIndex, marker: false, f: f, display: display, visible: visible)
            case .marker(let points, let width):
                style(layer, points: points, width: width, colorIndex: notes[index].colorIndex, marker: true, f: f, display: display, visible: visible)
            default: layer.isHidden = true
            }
        }

        buildShapes(document, f: f, display: display, visible: visible)
        if noteField != nil, document.tool != .note { commitNoteField() }

        // Pilihan.
        if let item = document.selection, document.tool == .select, let box = document.state.bounds(of: item) {
            let rect = EditorGeometry.canvasRect(fromImage: box, display: display, visible: visible)
                .offsetBy(dx: -display.minX, dy: -display.minY).insetBy(dx: -2, dy: -2)
            selectionLayer.path = CGPath(roundedRect: rect, cornerWidth: 3, cornerHeight: 3, transform: nil)
            selectionLayer.isHidden = false
        } else {
            selectionLayer.isHidden = true
        }

        // Draf yang sedang digambar.
        draftLayer.isHidden = true
        if let rect = draftRect {
            let r = EditorGeometry.canvasRect(fromImage: rect, display: display, visible: visible)
                .offsetBy(dx: -display.minX, dy: -display.minY)
            draftLayer.path = CGPath(rect: r, transform: nil)
            let solid = document.redactStyle == .solidBar
            draftLayer.fillColor = (solid ? NSColor(red: 0x26 / 255, green: 0x26 / 255, blue: 0x29 / 255, alpha: 0.9)
                                          : NSColor.white.withAlphaComponent(0.3)).cgColor
            draftLayer.strokeColor = NSColor.white.cgColor
            draftLayer.lineWidth = 1.5
            draftLayer.lineDashPattern = [4, 3]
            draftLayer.opacity = 1
            draftLayer.isHidden = false
        } else if !draftPoints.isEmpty {
            switch document.tool {
            case .privacy:
                let width = document.width(for: .privacy)
                draftLayer.path = StrokePath.path(draftPoints.map { local($0, display: display, visible: visible) })
                draftLayer.fillColor = nil
                draftLayer.strokeColor = NSColor.white.cgColor
                draftLayer.lineWidth = width * f
                draftLayer.lineDashPattern = nil
                draftLayer.opacity = 0.4
                draftLayer.isHidden = false
            case .pen, .marker:
                let marker = document.tool == .marker
                style(draftLayer, points: draftPoints,
                      width: document.width(for: marker ? .marker : .pen),
                      colorIndex: marker ? document.markerColor : document.penColor, marker: marker, f: f, display: display, visible: visible)
                draftLayer.isHidden = false
            default: break
            }
        }

        // Salin teks.
        let showWords = document.tool.isTextTool && !document.words.isEmpty
        wordsLayer.isHidden = !showWords
        pickedLayer.isHidden = !showWords || document.textRange == nil
        if showWords {
            let all = CGMutablePath()
            for index in document.words.indices {
                all.addRect(EditorGeometry.canvasRect(fromImage: document.sourceRect(ofWord: index), display: display, visible: visible)
                    .offsetBy(dx: -display.minX, dy: -display.minY))
            }
            wordsLayer.path = all
            if let range = document.textRange, range.upperBound < document.words.count {
                let picked = CGMutablePath()
                for index in range {
                    picked.addRect(EditorGeometry.canvasRect(fromImage: document.sourceRect(ofWord: index), display: display, visible: visible)
                        .offsetBy(dx: -display.minX, dy: -display.minY))
                }
                pickedLayer.path = picked
            }
        }
    }

    private func shape(path: CGPath, stroke: CGColor? = nil, fill: CGColor? = nil, width: CGFloat = 0, round: Bool = true) -> CAShapeLayer {
        let layer = CAShapeLayer()
        layer.path = path
        layer.strokeColor = stroke
        layer.fillColor = fill
        layer.lineWidth = width
        if round { layer.lineCap = .round; layer.lineJoin = .round }
        return layer
    }

    private func buildShapes(_ document: EditorDocument, f: CGFloat, display: CGRect, visible: CGRect) {
        shapesLayer.sublayers?.forEach { $0.removeFromSuperlayer() }
        shapesLayer.frame = CGRect(origin: .zero, size: display.size)
        let side = document.state.shortSide
        var items = document.state.annotations
        if let draft = draftNote {
            items.append(Annotation(id: UUID(), kind: draft, colorIndex: document.color(for: document.tool)))
        }
        let scale = window?.backingScaleFactor ?? 2
        func pt(_ p: CGPoint) -> CGPoint { local(p, display: display, visible: visible) }
        func rect(_ r: CGRect) -> CGRect {
            EditorGeometry.canvasRect(fromImage: r, display: display, visible: visible).offsetBy(dx: -display.minX, dy: -display.minY)
        }
        for item in items {
            let color = AnnotationPalette.color(item.colorIndex)
            switch item.kind {
            case .arrow(let from, let to):
                let width = EditorLimits.lineWidth(shortSide: side)
                let head = AnnotationMetrics.arrowHead(from: from, to: to, width: width)
                let line = CGMutablePath()
                line.move(to: pt(from)); line.addLine(to: pt(head.base))
                shapesLayer.addSublayer(shape(path: line, stroke: color, width: width * f))
                let tri = CGMutablePath()
                tri.move(to: pt(head.tip)); tri.addLine(to: pt(head.left)); tri.addLine(to: pt(head.right)); tri.closeSubpath()
                shapesLayer.addSublayer(shape(path: tri, stroke: color, fill: color, width: width * f * 0.5))
            case .rectangle(let r):
                let width = EditorLimits.lineWidth(shortSide: side)
                let c = rect(r)
                let radius = min(4 * f, c.width / 2, c.height / 2)
                shapesLayer.addSublayer(shape(path: CGPath(roundedRect: c, cornerWidth: radius, cornerHeight: radius, transform: nil),
                                              stroke: color, width: width * f))
            case .highlight(let r):
                let layer = shape(path: CGPath(rect: rect(r), transform: nil),
                                  fill: AnnotationPalette.color(item.colorIndex, alpha: EditorLimits.markerAlpha))
                layer.compositingFilter = "multiplyBlendMode"
                shapesLayer.addSublayer(layer)
            case .text(let string, let origin):
                let height = EditorLimits.textHeight(shortSide: side)
                let font = AnnotationMetrics.textFont(height: height)
                let box = rect(AnnotationMetrics.textRect(string, origin: origin, shortSide: side))
                let back = CALayer()
                back.frame = box
                back.backgroundColor = CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.85)
                back.cornerRadius = box.height / 2
                let pad = AnnotationMetrics.textPadding(height: height)
                let text = CATextLayer()
                text.string = string
                text.font = font
                text.fontSize = height * f
                text.foregroundColor = color
                text.contentsScale = scale
                text.frame = CGRect(x: pad.width * f, y: pad.height * f, width: box.width, height: AnnotationMetrics.lineHeight(of: font) * f)
                back.addSublayer(text)
                shapesLayer.addSublayer(back)
            case .step(let number, let center):
                let box = rect(AnnotationMetrics.stepRect(center: center, shortSide: side))
                let disc = shape(path: CGPath(ellipseIn: box, transform: nil), fill: color)
                shapesLayer.addSublayer(disc)
                let font = AnnotationMetrics.stepFont(diameter: box.width / max(f, 0.0001))
                let text = CATextLayer()
                text.string = String(number)
                text.font = font
                text.fontSize = CTFontGetSize(font) * f
                text.alignmentMode = .center
                text.foregroundColor = CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1)
                text.contentsScale = scale
                let lineHeight = AnnotationMetrics.lineHeight(of: font) * f
                text.frame = CGRect(x: box.minX, y: box.midY - lineHeight / 2, width: box.width, height: lineHeight)
                shapesLayer.addSublayer(text)
            case .pen, .marker:
                break
            }
        }
    }

    private func style(_ layer: CAShapeLayer, points: [CGPoint], width: CGFloat, colorIndex: Int, marker: Bool,
                       f: CGFloat, display: CGRect, visible: CGRect) {
        layer.path = StrokePath.path(points.map { local($0, display: display, visible: visible) })
        layer.strokeColor = AnnotationPalette.color(colorIndex)
        layer.fillColor = nil
        layer.lineWidth = max(width * f, 1)
        layer.lineDashPattern = nil
        layer.opacity = marker ? Float(EditorLimits.markerAlpha) : 1
    }

    private func updateCrop(_ document: EditorDocument, display: CGRect, visible: CGRect) {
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
        let cursor: NSCursor = document.tool.isTextTool ? .iBeam : (document.tool == .crop || document.tool == .picker || document.tool.drawsOnCanvas && document.tool != .note ? .crosshair : .arrow)
        addCursorRect(bounds, cursor: cursor)
        guard document.tool == .select, document.mode == .live else { return }
        for region in document.state.autoRegions {
            let rect = EditorGeometry.canvasRect(fromImage: region.rect, display: display, visible: visible)
            addCursorRect(rect.intersection(display), cursor: .pointingHand)
        }
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseMoved, .mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect],
                                       owner: self, userInfo: nil))
    }

    // MARK: Mouse

    private func imagePoint(_ event: NSEvent) -> CGPoint {
        EditorGeometry.imagePoint(fromCanvas: convert(event.locationInWindow, from: nil), display: display, visible: visible)
    }

    /// Kotak OCR di bawah kursor; target minimal 12 pt di kanvas.
    private func regionID(at event: NSEvent) -> Int? {
        guard let document, document.mode == .live, document.tool == .select else { return nil }
        let point = convert(event.locationInWindow, from: nil)
        let display = display, visible = visible
        var best: (id: Int, area: CGFloat)?
        for region in document.state.autoRegions {
            var rect = EditorGeometry.canvasRect(fromImage: region.rect, display: display, visible: visible)
            if rect.width < 12 { rect = rect.insetBy(dx: (rect.width - 12) / 2, dy: 0) }
            if rect.height < 12 { rect = rect.insetBy(dx: 0, dy: (rect.height - 12) / 2) }
            guard rect.contains(point) else { continue }
            let area = rect.width * rect.height
            if best == nil || area < best!.area { best = (region.id, area) }
        }
        return best?.id
    }

    /// Pipet: lup 9×9 piksel + teks warna di dekat kursor.
    private func updateLoupe(_ event: NSEvent?) {
        guard let document, document.tool == .picker, let event else {
            loupeLayer.isHidden = true; loupeLabel.isHidden = true
            return
        }
        lastPickerEvent = event
        let canvas = convert(event.locationInWindow, from: nil)
        let point = display.contains(canvas) ? imagePoint(event) : nil
        guard let image = document.loupe(at: point), let color = document.hoverColor else {
            loupeLayer.isHidden = true; loupeLabel.isHidden = true
            return
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        loupeLayer.contents = image
        loupeLabel.string = "\(color.hex)   \(color.rgbText.dropFirst(4).dropLast())"
        // Di kanan-bawah kursor; berbalik bila mepet tepi.
        var origin = CGPoint(x: canvas.x + 22, y: canvas.y + 22)
        if origin.x + 117 > bounds.maxX { origin.x = canvas.x - 22 - 117 }
        if origin.y + 117 + 24 > bounds.maxY { origin.y = canvas.y - 22 - 117 - 24 }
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

    override func mouseMoved(with event: NSEvent) {
        updateLoupe(event)
        let id = regionID(at: event)
        if id != hoveredRegion {
            hoveredRegion = id
            refresh()
        }
    }

    override func mouseExited(with event: NSEvent) {
        updateLoupe(nil)
        if hoveredRegion != nil { hoveredRegion = nil; refresh() }
    }

    override func mouseDown(with event: NSEvent) {
        window?.makeFirstResponder(self)
        guard let document else { return }
        switch document.tool {
        case .select:
            let canvas = convert(event.locationInWindow, from: nil)
            let point = imagePoint(event)
            if case .redaction(let id)? = document.selection, let frame = selectedRedactionFrame,
               let handle = EditorGeometry.handle(at: canvas, in: frame) {
                document.beginDrag()
                drag = .resizeItem(id, handle)
            } else if let item = document.state.hitItem(at: point, tolerance: 6 / max(zoom, 0.05)) {
                document.selection = item
                document.beginDrag()
                drag = .moveItem(last: point)
                refresh()
            } else if let id = regionID(at: event) {
                document.selection = nil
                document.toggleRegion(id: id)
            } else if document.selection != nil {
                document.selection = nil
                refresh()
            }
        case .box:
            drag = .newBox(start: imagePoint(event))
        case .arrow, .rectangle, .highlight:
            drag = .newNote(start: clamped(imagePoint(event)))
        case .step:
            document.addShape(.step(0, center: clamped(imagePoint(event))))
        case .note:
            if noteField != nil { commitNoteField(); return }
            beginNoteField(at: imagePoint(event), canvas: convert(event.locationInWindow, from: nil))
        case .privacy, .pen, .marker:
            drag = .stroke
            draftPoints = [clamped(imagePoint(event))]
        case .picker:
            updateLoupe(event)
            document.copyPickedColor()
        case .text, .textBlur:
            drag = .text
            let point = imagePoint(event)
            let local = CGPoint(x: point.x - document.state.cropRect.minX, y: point.y - document.state.cropRect.minY)
            textAnchor = TextExtraction.index(at: local, in: document.words)
            document.textRange = textAnchor.map { $0...$0 }
            refresh()
        case .crop:
            guard let draft = document.cropDraft else { return }
            let canvas = convert(event.locationInWindow, from: nil)
            let frame = EditorGeometry.canvasRect(fromImage: draft, display: display, visible: visible)
            let point = imagePoint(event)
            if let handle = EditorGeometry.handle(at: canvas, in: frame) {
                drag = .resize(handle)
            } else if frame.contains(canvas) {
                drag = .move(last: point)
            } else {
                drag = .newCrop(start: point)
            }
        }
    }

    private static func isBigEnough(_ kind: AnnotationKind) -> Bool {
        let minSide = EditorLimits.minShapeSide
        switch kind {
        case .arrow(let a, let b): return hypot(a.x - b.x, a.y - b.y) >= minSide
        case .rectangle(let r), .highlight(let r): return r.width >= minSide && r.height >= minSide
        default: return true
        }
    }

    // MARK: Teks anotasi

    func controlTextDidEndEditing(_ obj: Notification) { commitNoteField() }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
        if selector == #selector(NSResponder.insertNewline(_:)) || selector == #selector(NSResponder.cancelOperation(_:)) {
            commitNoteField()
            return true
        }
        return false
    }

    private func beginNoteField(at imagePoint: CGPoint, canvas: CGPoint) {
        guard let document else { return }
        let side = document.state.shortSide
        let height = EditorLimits.textHeight(shortSide: side)
        let f = EditorGeometry.factor(visible: visible, display: display)
        let field = NSTextField(frame: .zero)
        field.font = NSFont.systemFont(ofSize: max(height * f, 12), weight: .semibold)
        field.textColor = NSColor(cgColor: AnnotationPalette.color(document.color(for: .note))) ?? .black
        field.backgroundColor = NSColor.white.withAlphaComponent(0.9)
        field.drawsBackground = true
        field.isBordered = false
        field.focusRingType = .none
        field.placeholderString = "Type…"
        field.cell?.usesSingleLineMode = true
        field.cell?.isScrollable = true
        field.delegate = self
        field.sizeToFit()
        let width = max(180, min(360, bounds.maxX - canvas.x - 8))
        field.frame = CGRect(x: canvas.x, y: canvas.y, width: width, height: max(field.frame.height, 22))
        noteFieldOrigin = clamped(imagePoint)
        addSubview(field)
        noteField = field
        window?.makeFirstResponder(field)
    }

    fileprivate func commitNoteField() {
        guard let field = noteField, let document else { return }
        noteField = nil
        let string = field.stringValue
        field.delegate = nil
        field.removeFromSuperview()
        window?.makeFirstResponder(self)
        guard !string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        document.addShape(.text(string, origin: noteFieldOrigin))
    }

    private func clamped(_ point: CGPoint) -> CGPoint {
        let size = document?.imageSize ?? .zero
        return CGPoint(x: min(max(point.x, 0), size.width), y: min(max(point.y, 0), size.height))
    }

    override func mouseDragged(with event: NSEvent) {
        guard let document, let drag else { return }
        let imageBounds = CGRect(origin: .zero, size: document.imageSize)
        let point = imagePoint(event)
        switch drag {
        case .moveItem(let last):
            guard let item = document.selection else { return }
            document.updateDrag(document.state.moving(item, by: CGSize(width: point.x - last.x, height: point.y - last.y)))
            self.drag = .moveItem(last: point)
            return
        case .resizeItem(let id, let handle):
            document.updateDrag(document.state.resizingRedaction(id, handle: handle, to: clamped(point),
                                                                 lockAspect: event.modifierFlags.contains(.shift)))
            return
        case .newNote(let start):
            var end = clamped(point)
            let shift = event.modifierFlags.contains(.shift)
            switch document.tool {
            case .arrow:
                if shift { end = clamped(AnnotationMetrics.snapped45(from: start, to: end)) }
                draftNote = .arrow(from: start, to: end)
            case .rectangle, .highlight:
                let r = shift ? AnnotationMetrics.squareRect(from: start, to: end)
                              : CGRect(x: min(start.x, end.x), y: min(start.y, end.y), width: abs(start.x - end.x), height: abs(start.y - end.y))
                let clip = r.intersection(CGRect(origin: .zero, size: document.imageSize))
                draftNote = document.tool == .rectangle ? .rectangle(clip) : .highlight(clip)
            default: break
            }
            refresh()
            return
        case .newBox(let start):
            let end = clamped(point)
            draftRect = CGRect(x: min(start.x, end.x), y: min(start.y, end.y), width: abs(start.x - end.x), height: abs(start.y - end.y))
            refresh()
            return
        case .stroke:
            let next = clamped(point)
            if let last = draftPoints.last, hypot(next.x - last.x, next.y - last.y) >= max(1 / max(zoom, 0.05), 1) {
                draftPoints.append(next)
                refresh()
            }
            return
        case .text:
            let local = CGPoint(x: point.x - document.state.cropRect.minX, y: point.y - document.state.cropRect.minY)
            if let anchor = textAnchor, let index = TextExtraction.index(at: local, in: document.words, slack: 14) {
                document.textRange = min(anchor, index)...max(anchor, index)
                refresh()
            }
            return
        default:
            break
        }
        guard document.tool == .crop, let draft = document.cropDraft else { return }
        let bounds = imageBounds
        switch drag {
        case .newCrop(let start):
            document.cropDraft = EditorGeometry.newCrop(from: start, to: point, bounds: bounds)
        case .resize(let handle):
            document.cropDraft = EditorGeometry.resize(draft, handle: handle, to: point, bounds: bounds,
                                                       lockAspect: event.modifierFlags.contains(.shift))
        case .move(let last):
            document.cropDraft = EditorGeometry.move(draft, by: CGSize(width: point.x - last.x, height: point.y - last.y), within: bounds)
            self.drag = .move(last: point)
        default:
            break
        }
    }

    override func mouseUp(with event: NSEvent) {
        guard let document else { drag = nil; return }
        switch drag {
        case .moveItem, .resizeItem:
            document.endDrag()
        case .newBox:
            if let rect = draftRect { document.addRedaction(rect) }
        case .newNote:
            if let kind = draftNote, Self.isBigEnough(kind) { document.addShape(kind) }
        case .text where document.tool == .textBlur:
            document.blurSelectedWords()
        case .stroke:
            let points = StrokePath.thinned(draftPoints, minimumDistance: 1)
            if !points.isEmpty {
                switch document.tool {
                case .privacy: document.addPrivacyStroke(points)
                case .pen: document.addStroke(points, marker: false)
                case .marker: document.addStroke(points, marker: true)
                default: break
                }
            }
        default:
            break
        }
        drag = nil
        draftRect = nil
        draftNote = nil
        draftPoints = []
        textAnchor = nil
        refresh()
    }
}

/// Jembatan SwiftUI → kanvas.
struct EditorCanvas: NSViewRepresentable {
    @ObservedObject var document: EditorDocument

    func makeNSView(context: Context) -> EditorCanvasView {
        let view = EditorCanvasView()
        view.document = document
        return view
    }

    func updateNSView(_ view: EditorCanvasView, context: Context) {
        view.document = document
        view.refresh()
    }
}
