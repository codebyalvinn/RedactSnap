import CoreGraphics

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

    private static func stroke(_ points: [CGPoint], width: CGFloat, color: CGColor, in context: CGContext,
                               scale: CGFloat, offset: CGPoint, visibleHeight: CGFloat) {
        let mapped = points.map { CGPoint(x: ($0.x - offset.x) * scale, y: (visibleHeight - ($0.y - offset.y)) * scale) }
        context.setStrokeColor(color)
        context.setLineWidth(width * scale)
        context.addPath(StrokePath.path(mapped))
        context.strokePath()
    }
}
