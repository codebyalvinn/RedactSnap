import AppKit

/// Menggambar item pengguna: goresan, bentuk, pilihan, draf, dan kotak kata.
extension EditorCanvasView {
    func updateItems(_ document: EditorDocument, display: CGRect, visible: CGRect) {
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

    func buildShapes(_ document: EditorDocument, f: CGFloat, display: CGRect, visible: CGRect) {
        shapesLayer.sublayers?.forEach { $0.removeFromSuperlayer() }
        shapesLayer.frame = CGRect(origin: .zero, size: display.size)
        let side = document.state.shortSide
        var items = document.state.annotations
        if let draft = draftNote {
            items.append(Annotation(id: UUID(), kind: draft, colorIndex: document.color(for: document.tool)))
        }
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
}
