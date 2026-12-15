import CoreGraphics

/// Menggambar anotasi (pena, marker) ke `CGContext`. Dipakai kanvas dan hasil akhir agar sama.
enum AnnotationPainter {
    /// `context` berorigin kiri-bawah (CGContext biasa); `visibleHeight` = tinggi area yang digambar (piksel sumber), dipakai membalik y.
    /// `scale`: piksel sumber → piksel konteks. `offset`: sudut kiri-atas area crop (piksel sumber).
    static func draw(_ annotations: [Annotation], in context: CGContext, scale: CGFloat, offset: CGPoint, visibleHeight: CGFloat) {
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
            default:
                break
            }
        }
        context.restoreGState()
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
