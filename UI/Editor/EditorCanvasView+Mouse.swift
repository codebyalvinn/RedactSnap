import AppKit

/// Klik dan seret di kanvas sesuai alat aktif.
extension EditorCanvasView {
    func imagePoint(_ event: NSEvent) -> CGPoint {
        EditorGeometry.imagePoint(fromCanvas: convert(event.locationInWindow, from: nil), display: displayArea, visible: visible)
    }

    /// Kotak OCR di bawah kursor; target minimal 12 pt di kanvas.
    private func regionID(at event: NSEvent) -> Int? {
        guard let document, document.mode == .live, document.tool == .select else { return nil }
        let point = convert(event.locationInWindow, from: nil)
        let visible = visible
        var best: (id: Int, area: CGFloat)?
        for region in document.state.autoRegions {
            var rect = EditorGeometry.canvasRect(fromImage: region.rect, display: displayArea, visible: visible)
            if rect.width < 12 { rect = rect.insetBy(dx: (rect.width - 12) / 2, dy: 0) }
            if rect.height < 12 { rect = rect.insetBy(dx: 0, dy: (rect.height - 12) / 2) }
            guard rect.contains(point) else { continue }
            let area = rect.width * rect.height
            if best.map({ area < $0.area }) ?? true { best = (region.id, area) }
        }
        return best?.id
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
                activeDrag = .resizeItem(id, handle)
            } else if let item = document.state.hitItem(at: point, tolerance: 6 / max(zoom, 0.05)) {
                document.selection = item
                document.beginDrag()
                activeDrag = .moveItem(last: point)
                refresh()
            } else if let id = regionID(at: event) {
                document.selection = nil
                document.toggleRegion(id: id)
            } else if document.selection != nil {
                document.selection = nil
                refresh()
            }
        case .box:
            activeDrag = .newBox(start: imagePoint(event))
        case .arrow, .rectangle, .highlight:
            activeDrag = .newNote(start: clamped(imagePoint(event)))
        case .privacy, .pen, .marker:
            activeDrag = .stroke
            draftPoints = [clamped(imagePoint(event))]
        case .picker:
            updateLoupe(event)
            document.copyPickedColor()
        case .text, .textBlur:
            activeDrag = .text
            let point = imagePoint(event)
            let local = CGPoint(x: point.x - document.state.cropRect.minX, y: point.y - document.state.cropRect.minY)
            textAnchor = TextExtraction.index(at: local, in: document.words)
            document.textRange = textAnchor.map { $0...$0 }
            refresh()
        case .crop:
            guard let draft = document.cropDraft else { return }
            let canvas = convert(event.locationInWindow, from: nil)
            let frame = EditorGeometry.canvasRect(fromImage: draft, display: displayArea, visible: visible)
            let point = imagePoint(event)
            if let handle = EditorGeometry.handle(at: canvas, in: frame) {
                activeDrag = .resize(handle)
            } else if frame.contains(canvas) {
                activeDrag = .move(last: point)
            } else {
                activeDrag = .newCrop(start: point)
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

    private func clamped(_ point: CGPoint) -> CGPoint {
        let size = document?.imageSize ?? .zero
        return CGPoint(x: min(max(point.x, 0), size.width), y: min(max(point.y, 0), size.height))
    }

    override func mouseDragged(with event: NSEvent) {
        guard let document, let drag = activeDrag else { return }
        let imageBounds = CGRect(origin: .zero, size: document.imageSize)
        let point = imagePoint(event)
        switch drag {
        case .moveItem(let last):
            guard let item = document.selection else { return }
            document.updateDrag(document.state.moving(item, by: CGSize(width: point.x - last.x, height: point.y - last.y)))
            activeDrag = .moveItem(last: point)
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
            activeDrag = .move(last: point)
        default:
            break
        }
    }

    override func mouseUp(with event: NSEvent) {
        guard let document else { activeDrag = nil; return }
        switch activeDrag {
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
        activeDrag = nil
        draftRect = nil
        draftNote = nil
        draftPoints = []
        textAnchor = nil
        refresh()
    }
}
