import CoreGraphics

/// Menambah, menghapus, dan mengatur gaya/ukuran item buatan pengguna.
extension EditorDocument {
    /// Lebar goresan alat (piksel sumber) = default × pengali slider.
    func width(for tool: EditorTool) -> CGFloat {
        let side = min(state.imageSize.width, state.imageSize.height)
        switch tool {
        case .privacy: return EditorLimits.privacyWidth(shortSide: side) * privacySize
        case .marker: return EditorLimits.markerWidth(shortSide: side) * markerSize
        default: return EditorLimits.penWidth(shortSide: side) * penSize
        }
    }

    /// Pengali ukuran yang ditampilkan slider: item terpilih bila ada goresan, selain itu alat aktif.
    var sizeValue: Double {
        get {
            if let item = selection, let width = state.strokeWidth(of: item) {
                let side = min(state.imageSize.width, state.imageSize.height)
                let base: CGFloat
                switch item {
                case .privacy: base = EditorLimits.privacyWidth(shortSide: side)
                case .annotation:
                    if case .marker? = state.annotations.first(where: { if case .annotation(let id) = item { return $0.id == id }; return false })?.kind {
                        base = EditorLimits.markerWidth(shortSide: side)
                    } else { base = EditorLimits.penWidth(shortSide: side) }
                case .redaction: base = 1
                }
                return Double(width / max(base, 1))
            }
            switch tool { case .privacy: return privacySize; case .marker: return markerSize; default: return penSize }
        }
        set {
            let value = min(max(newValue, EditorLimits.sizeRange.lowerBound), EditorLimits.sizeRange.upperBound)
            switch tool { case .privacy: privacySize = value; case .marker: markerSize = value; case .pen: penSize = value; default: break }
            if let item = selection, state.strokeWidth(of: item) != nil {
                let side = min(state.imageSize.width, state.imageSize.height)
                let base: CGFloat
                switch item {
                case .privacy: base = EditorLimits.privacyWidth(shortSide: side)
                default: base = tool == .marker ? EditorLimits.markerWidth(shortSide: side) : EditorLimits.penWidth(shortSide: side)
                }
                updateDrag(state.settingStrokeWidth(item, to: base * CGFloat(value)))
            }
            objectWillChange.send()
        }
    }

    func reject() { show(message: "Item limit reached (\(EditorLimits.maxItems))", for: 2) }

    private var shortSide: CGFloat { min(state.imageSize.width, state.imageSize.height) }

    func addRedaction(_ rect: CGRect) {
        guard let result = state.addingRedaction(rect, style: redactStyle) else {
            if state.isAtItemLimit { reject() }
            return
        }
        commit(result.state)
        selection = result.item
    }

    func addPrivacyStroke(_ points: [CGPoint]) {
        guard let result = state.addingPrivacyStroke(points, width: width(for: .privacy)) else {
            if state.isAtItemLimit { reject() }
            return
        }
        commit(result.state)
    }

    func addStroke(_ points: [CGPoint], marker: Bool) {
        let kind: AnnotationKind = marker
            ? .marker(points: points, width: width(for: .marker))
            : .pen(points: points, width: width(for: .pen))
        guard let result = state.addingAnnotation(kind, colorIndex: marker ? markerColor : penColor) else {
            if state.isAtItemLimit { reject() }
            return
        }
        commit(result.state)
    }

    /// Warna alat: marker dan sorot memakai warna sorot (kuning); alat lain warna tinta (merah).
    func color(for tool: EditorTool) -> Int { (tool == .marker || tool == .highlight) ? markerColor : penColor }

    /// Panah, kotak, sorot; satu langkah undo.
    @discardableResult
    func addShape(_ kind: AnnotationKind) -> Bool {
        guard let result = state.addingAnnotation(kind, colorIndex: color(for: tool)) else {
            if state.isAtItemLimit { reject() }
            return false
        }
        commit(result.state)
        return true
    }

    /// Pratinjau uji: satu contoh tiap jenis anotasi (hanya dipanggil dari `UIPreview`).
    func seedAnnotationsForPreview() {
        let w = state.imageSize.width, h = state.imageSize.height
        let kinds: [(AnnotationKind, Int)] = [
            (.highlight(CGRect(x: w * 0.06, y: h * 0.10, width: w * 0.4, height: h * 0.07)), 3),
            (.rectangle(CGRect(x: w * 0.05, y: h * 0.38, width: w * 0.45, height: h * 0.2)), 1),
            (.arrow(from: CGPoint(x: w * 0.8, y: h * 0.2), to: CGPoint(x: w * 0.55, y: h * 0.45)), 2)
        ]
        for (kind, color) in kinds { if let r = state.addingAnnotation(kind, colorIndex: color) { commit(r.state) } }
    }

    func deleteSelection() {
        guard let item = selection else { return }
        selection = nil
        commit(state.removing(item))
    }

    /// Warna: mengubah warna alat aktif dan, bila ada anotasi terpilih, warnanya.
    func setColor(_ index: Int) {
        guard (1...AnnotationPalette.count).contains(index) else { return }
        if tool == .marker || tool == .highlight { markerColor = index } else { penColor = index }
        if let item = selection, case .annotation = item { commit(state.recoloring(item, to: index)) }
    }

    func setStyle(_ style: RedactionStyle) {
        redactStyle = style
        if let item = selection, case .redaction = item { commit(state.restyling(item, to: style)) }
    }

    /// `⇧B`: gaya sensor berikutnya (Blur → Pixelate → Solid Bar).
    func cycleStyle() {
        let all = RedactionStyle.allCases
        let next = all[((all.firstIndex(of: redactStyle) ?? 0) + 1) % all.count]
        setStyle(next)
    }
}
