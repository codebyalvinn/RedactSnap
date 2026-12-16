import CoreGraphics
import Foundation

/// Operasi murni pada item di `EditorState`: hit test, pindah, ubah ukuran, hapus, warna, gaya.
extension EditorState {
    /// Item paling atas di bawah `point` (piksel sumber). Urutan tumpukan: anotasi di atas goresan
    /// privasi di atas kotak sensor; di dalam kelompok, yang terakhir ditambah paling atas.
    func hitItem(at point: CGPoint, tolerance: CGFloat) -> EditorItemID? {
        for annotation in annotations.reversed() where annotation.kind.hit(point, tolerance: tolerance, shortSide: shortSide) {
            return .annotation(annotation.id)
        }
        for stroke in privacyStrokes.reversed()
        where StrokePath.distance(from: point, to: stroke.points) <= max(stroke.width / 2, tolerance) {
            return .privacy(stroke.id)
        }
        for redaction in redactions.reversed() where redaction.rect.insetBy(dx: -tolerance, dy: -tolerance).contains(point) {
            return .redaction(redaction.id)
        }
        return nil
    }

    func bounds(of item: EditorItemID) -> CGRect? {
        switch item {
        case .redaction(let id): return redactions.first { $0.id == id }?.rect
        case .privacy(let id): return privacyStrokes.first { $0.id == id }?.bounds
        case .annotation(let id):
            return annotations.first(where: { $0.id == id })?.kind.bounds(shortSide: shortSide)
        }
    }

    var shortSide: CGFloat { min(imageSize.width, imageSize.height) }

    /// Menggeser item; hasilnya dijepit agar tetap di dalam gambar.
    func moving(_ item: EditorItemID, by delta: CGSize) -> EditorState {
        guard let box = bounds(of: item) else { return self }
        let imageBounds = CGRect(origin: .zero, size: imageSize)
        let moved = EditorGeometry.move(box, by: delta, within: imageBounds)
        let applied = CGSize(width: moved.minX - box.minX, height: moved.minY - box.minY)
        var next = self
        switch item {
        case .redaction(let id):
            if let i = next.redactions.firstIndex(where: { $0.id == id }) {
                next.redactions[i].rect = next.redactions[i].rect.offsetBy(dx: applied.width, dy: applied.height)
            }
        case .privacy(let id):
            if let i = next.privacyStrokes.firstIndex(where: { $0.id == id }) {
                next.privacyStrokes[i].points = StrokePath.translated(next.privacyStrokes[i].points, by: applied)
            }
        case .annotation(let id):
            if let i = next.annotations.firstIndex(where: { $0.id == id }) {
                next.annotations[i].kind = next.annotations[i].kind.translated(by: applied)
            }
        }
        return next
    }

    func resizingRedaction(_ id: UUID, handle: CropHandle, to point: CGPoint, lockAspect: Bool = false) -> EditorState {
        guard let i = redactions.firstIndex(where: { $0.id == id }) else { return self }
        var next = self
        next.redactions[i].rect = EditorGeometry.resize(redactions[i].rect, handle: handle, to: point,
                                                        bounds: CGRect(origin: .zero, size: imageSize),
                                                        minSide: EditorLimits.minRedactionSide, lockAspect: lockAspect)
        return next
    }

    func removing(_ item: EditorItemID) -> EditorState {
        var next = self
        switch item {
        case .redaction(let id): next.redactions.removeAll { $0.id == id }
        case .privacy(let id): next.privacyStrokes.removeAll { $0.id == id }
        case .annotation(let id): next.annotations.removeAll { $0.id == id }
        }
        return next
    }

    func recoloring(_ item: EditorItemID, to colorIndex: Int) -> EditorState {
        guard case .annotation(let id) = item, let i = annotations.firstIndex(where: { $0.id == id }) else { return self }
        var next = self
        next.annotations[i].colorIndex = colorIndex
        return next
    }

    func restyling(_ item: EditorItemID, to style: RedactionStyle) -> EditorState {
        guard case .redaction(let id) = item, let i = redactions.firstIndex(where: { $0.id == id }) else { return self }
        var next = self
        next.redactions[i].style = style
        return next
    }

    /// Menambah kotak sensor; `nil` bila terlalu kecil atau batas item tercapai.
    func addingRedaction(_ rect: CGRect, style: RedactionStyle) -> (state: EditorState, item: EditorItemID)? {
        let clamped = rect.standardized.intersection(CGRect(origin: .zero, size: imageSize))
        guard itemCount < EditorLimits.maxItems, !clamped.isNull,
              clamped.width >= EditorLimits.minRedactionSide, clamped.height >= EditorLimits.minRedactionSide else { return nil }
        let redaction = ManualRedaction(id: UUID(), rect: clamped, style: style)
        var next = self
        next.redactions.append(redaction)
        return (next, .redaction(redaction.id))
    }

    /// Beberapa kotak sekaligus (Sensor Teks) sebagai satu perubahan. Gagal seluruhnya bila melewati batas item.
    func addingRedactions(_ rects: [CGRect], style: RedactionStyle) -> EditorState? {
        let bounds = CGRect(origin: .zero, size: imageSize)
        let valid = rects.map { $0.standardized.intersection(bounds) }.filter {
            !$0.isNull && $0.width >= EditorLimits.minRedactionSide && $0.height >= EditorLimits.minRedactionSide
        }
        guard !valid.isEmpty, itemCount + valid.count <= EditorLimits.maxItems else { return nil }
        var next = self
        next.redactions += valid.map { ManualRedaction(id: UUID(), rect: $0, style: style) }
        return next
    }

    func addingPrivacyStroke(_ points: [CGPoint], width: CGFloat) -> (state: EditorState, item: EditorItemID)? {
        guard itemCount < EditorLimits.maxItems, !points.isEmpty else { return nil }
        let stroke = PrivacyStroke(id: UUID(), points: points, width: width)
        var next = self
        next.privacyStrokes.append(stroke)
        return (next, .privacy(stroke.id))
    }

    func addingAnnotation(_ kind: AnnotationKind, colorIndex: Int) -> (state: EditorState, item: EditorItemID)? {
        guard itemCount < EditorLimits.maxItems else { return nil }
        let annotation = Annotation(id: UUID(), kind: kind, colorIndex: colorIndex)
        var next = self
        next.annotations.append(annotation)
        return (next, .annotation(annotation.id))
    }

    /// Panah, kotak, sorot, teks, dan nomor langkah. Nomor langkah memakai penghitung `nextStep` (tidak menomori ulang saat hapus).
    func addingShape(_ kind: AnnotationKind, colorIndex: Int) -> (state: EditorState, item: EditorItemID)? {
        guard itemCount < EditorLimits.maxItems else { return nil }
        var kind = kind
        var next = self
        switch kind {
        case .step(_, let center): kind = .step(nextStep, center: center); next.nextStep += 1
        case .text(let string, let origin):
            let trimmed = String(string.prefix(EditorLimits.maxTextLength)).trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return nil }
            kind = .text(trimmed, origin: origin)
        default: break
        }
        let annotation = Annotation(id: UUID(), kind: kind, colorIndex: colorIndex)
        next.annotations.append(annotation)
        return (next, .annotation(annotation.id))
    }

    /// Lebar goresan (pena, marker, pena privasi) item terpilih, atau nil bila bukan goresan.
    func strokeWidth(of item: EditorItemID) -> CGFloat? {
        switch item {
        case .privacy(let id): return privacyStrokes.first { $0.id == id }?.width
        case .annotation(let id):
            guard let annotation = annotations.first(where: { $0.id == id }) else { return nil }
            switch annotation.kind {
            case .pen(_, let width), .marker(_, let width): return width
            default: return nil
            }
        case .redaction: return nil
        }
    }

    func settingStrokeWidth(_ item: EditorItemID, to width: CGFloat) -> EditorState {
        var next = self
        switch item {
        case .privacy(let id):
            if let i = next.privacyStrokes.firstIndex(where: { $0.id == id }) { next.privacyStrokes[i].width = width }
        case .annotation(let id):
            if let i = next.annotations.firstIndex(where: { $0.id == id }) {
                switch next.annotations[i].kind {
                case .pen(let points, _): next.annotations[i].kind = .pen(points: points, width: width)
                case .marker(let points, _): next.annotations[i].kind = .marker(points: points, width: width)
                default: break
                }
            }
        case .redaction: break
        }
        return next
    }

    var isAtItemLimit: Bool { itemCount >= EditorLimits.maxItems }
}
