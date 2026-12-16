import AppKit

/// Menggambar anotasi (pena, marker) ke `CGContext`. Dipakai kanvas dan hasil akhir agar sama.
enum AnnotationPainter {
    /// `context` berorigin kiri-bawah (CGContext biasa); `visibleHeight` = tinggi area yang digambar (piksel sumber), dipakai membalik y.
    /// `scale`: piksel sumber → piksel konteks. `offset`: sudut kiri-atas area crop (piksel sumber).
    static func draw(_ annotations: [Annotation], in context: CGContext, scale: CGFloat, offset: CGPoint, visibleHeight: CGFloat,
                     shortSide: CGFloat) {
        context.saveGState()
        context.setLineCap(.round)
        context.setLineJoin(.round)
        for annotation in annotations {
            switch annotation.kind {
            case .pen(let points, let width):
                stroke(points, width: width, color: AnnotationPalette.color(annotation.colorIndex),
                       in: context, scale: scale, offset: offset, visibleHeight: visibleHeight)
            case .marker(let points, let width):
                // Marker: goresan tunggal semi-transparan (alpha dipakai pada seluruh goresan, bukan per ruas).
                context.setAlpha(EditorLimits.markerAlpha)
                context.beginTransparencyLayer(auxiliaryInfo: nil)
                stroke(points, width: width, color: AnnotationPalette.color(annotation.colorIndex),
                       in: context, scale: scale, offset: offset, visibleHeight: visibleHeight)
                context.endTransparencyLayer()
                context.setAlpha(1)
            case .arrow(let from, let to):
                let width = EditorLimits.lineWidth(shortSide: shortSide)
                let head = AnnotationMetrics.arrowHead(from: from, to: to, width: width)
                let color = AnnotationPalette.color(annotation.colorIndex)
                context.setStrokeColor(color)
                context.setFillColor(color)
                context.setLineWidth(width * scale)
                context.move(to: map(from, scale, offset, visibleHeight))
                context.addLine(to: map(head.base, scale, offset, visibleHeight))
                context.strokePath()
                context.move(to: map(head.tip, scale, offset, visibleHeight))
                context.addLine(to: map(head.left, scale, offset, visibleHeight))
                context.addLine(to: map(head.right, scale, offset, visibleHeight))
                context.closePath()
                context.setLineWidth(width * scale * 0.5)
                context.drawPath(using: .fillStroke)
            case .rectangle(let rect):
                let width = EditorLimits.lineWidth(shortSide: shortSide)
                context.setStrokeColor(AnnotationPalette.color(annotation.colorIndex))
                context.setLineWidth(width * scale)
                let r = mapRect(rect, scale, offset, visibleHeight)
                let radius = min(4 * scale, r.width / 2, r.height / 2)
                context.addPath(CGPath(roundedRect: r, cornerWidth: radius, cornerHeight: radius, transform: nil))
                context.strokePath()
            case .highlight(let rect):
                context.saveGState()
                context.setBlendMode(.multiply)
                context.setFillColor(AnnotationPalette.color(annotation.colorIndex, alpha: EditorLimits.markerAlpha))
                context.fill(mapRect(rect, scale, offset, visibleHeight))
                context.restoreGState()
            case .text(let string, let origin):
                let height = EditorLimits.textHeight(shortSide: shortSide)
                let font = AnnotationMetrics.textFont(height: height)
                let rect = AnnotationMetrics.textRect(string, origin: origin, shortSide: shortSide)
                let r = mapRect(rect, scale, offset, visibleHeight)
                context.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.85))
                context.addPath(CGPath(roundedRect: r, cornerWidth: r.height / 2, cornerHeight: r.height / 2, transform: nil))
                context.fillPath()
                let pad = AnnotationMetrics.textPadding(height: height)
                drawLine(string, font: font, color: AnnotationPalette.color(annotation.colorIndex), in: context, scale: scale,
                         origin: CGPoint(x: r.minX + pad.width * scale, y: r.minY + pad.height * scale))
            case .step(let number, let center):
                let rect = AnnotationMetrics.stepRect(center: center, shortSide: shortSide)
                let r = mapRect(rect, scale, offset, visibleHeight)
                context.setFillColor(AnnotationPalette.color(annotation.colorIndex))
                context.fillEllipse(in: r)
                let font = AnnotationMetrics.stepFont(diameter: rect.width)
                let text = String(number)
                let width = AnnotationMetrics.lineWidth(text, font: font) * scale
                let lineHeight = AnnotationMetrics.lineHeight(of: font) * scale
                drawLine(text, font: font, color: CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1), in: context, scale: scale,
                         origin: CGPoint(x: r.midX - width / 2, y: r.midY - lineHeight / 2))
            }
        }
        context.restoreGState()
    }

    private static func map(_ p: CGPoint, _ scale: CGFloat, _ offset: CGPoint, _ visibleHeight: CGFloat) -> CGPoint {
        CGPoint(x: (p.x - offset.x) * scale, y: (visibleHeight - (p.y - offset.y)) * scale)
    }

    private static func mapRect(_ rect: CGRect, _ scale: CGFloat, _ offset: CGPoint, _ visibleHeight: CGFloat) -> CGRect {
        CGRect(x: (rect.minX - offset.x) * scale, y: (visibleHeight - (rect.maxY - offset.y)) * scale,
               width: rect.width * scale, height: rect.height * scale)
    }

    /// `origin` = pojok kiri-bawah kotak baris (koordinat konteks, y ke atas).
    private static func drawLine(_ string: String, font: CTFont, color: CGColor, in context: CGContext, scale: CGFloat, origin: CGPoint) {
        let scaled = CTFontCreateCopyWithAttributes(font, CTFontGetSize(font) * scale, nil, nil)
        let attributes: [NSAttributedString.Key: Any] = [.font: scaled, NSAttributedString.Key(kCTForegroundColorAttributeName as String): color]
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: string, attributes: attributes))
        context.textPosition = CGPoint(x: origin.x, y: origin.y + CTFontGetDescent(scaled))
        CTLineDraw(line, context)
    }

    private static func stroke(_ points: [CGPoint], width: CGFloat, color: CGColor, in context: CGContext,
                               scale: CGFloat, offset: CGPoint, visibleHeight: CGFloat) {
        let mapped = points.map { CGPoint(x: ($0.x - offset.x) * scale, y: (visibleHeight - ($0.y - offset.y)) * scale) }
        context.setStrokeColor(color)
        context.setLineWidth(width * scale)
        context.addPath(StrokePath.path(mapped))
        context.strokePath()
    }
}
