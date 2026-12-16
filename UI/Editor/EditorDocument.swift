import AppKit
import Combine
import os

/// Pemilik gambar + keadaan + riwayat undo satu sesi editor. Semua dilepas di `release()`.
@MainActor
final class EditorDocument: ObservableObject {
    private static let logger = Logger(subsystem: "com.redactsnap.app", category: "editor")

    let mode: EditorSourceMode
    /// Piksel per titik gambar sumber (Retina = 2), dipakai agar hasil tetap seukuran aslinya.
    let scale: CGFloat
    private(set) var historyEntryID: UUID?
    /// Jumlah sensor yang sudah dipanggang di mode `committed` (tidak bisa dibuka lagi).
    let bakedCount: Int

    @Published private(set) var state: EditorState
    @Published private(set) var canUndo = false
    @Published private(set) var canRedo = false
    @Published private(set) var hasChanges = false
    @Published private(set) var previewImage: CGImage?
    @Published var tool: EditorTool = .select
    /// Gaya sensor terakhir; diingat setelah restart.
    @Published var redactStyle: RedactionStyle = EditorDocument.savedStyle {
        didSet { if redactStyle != oldValue { AppDefaults.store.set(redactStyle.rawValue, forKey: Self.styleKey) } }
    }
    static let styleKey = "editorRedactStyle"
    /// Format salinan color picker (hex / RGB); diingat setelah restart.
    @Published var pickerFormat: ColorFormat = ColorFormat(rawValue: AppDefaults.store.string(forKey: "editorPickerFormat") ?? "") ?? .hex {
        didSet { AppDefaults.store.set(pickerFormat.rawValue, forKey: "editorPickerFormat") }
    }
    /// Warna di bawah kursor pipet (piksel hasil tersensor), `nil` di luar gambar.
    @Published private(set) var hoverColor: RGB8?
    /// Render resolusi penuh + crop (dengan sensor dan anotasi) yang dibaca pipet; hanya ada saat alat Pipet aktif.
    private var samplingImage: CGImage?
    private var samplingRevision = -1
    private var samplingTask: Task<Void, Never>?
    static var savedStyle: RedactionStyle {
        AppDefaults.store.string(forKey: styleKey).flatMap(RedactionStyle.init(rawValue:)) ?? .blur
    }
    @Published var penColor = AnnotationPalette.defaultPen
    @Published var markerColor = AnnotationPalette.defaultMarker
    @Published var selection: EditorItemID?
    /// Petunjuk pintasan untuk tombol toolbar yang sedang di-hover (tampil di bawah tombol Done).
    struct ShortcutHint: Equatable { let name: String; let key: String }
    @Published var hoveredHint: ShortcutHint?

    // MARK: Zoom
    /// 1 = pas di jendela. Geser dalam titik kanvas, dijepit oleh `EditorGeometry`.
    @Published private(set) var zoom: CGFloat = 1
    @Published private(set) var pan: CGSize = .zero
    /// Ukuran kanvas terakhir; diisi kanvas saat layout.
    var canvasBounds: CGRect = .zero {
        didSet { if oldValue.size != canvasBounds.size { objectWillChange.send() } }
    }
    static let maxPercent: CGFloat = 800
    static let zoomStep: CGFloat = 1.25

    private var fitFactor: CGFloat {
        let fit = EditorGeometry.displayRect(visible: visibleRect, in: canvasBounds)
        return visibleRect.width > 0 ? fit.width / visibleRect.width : 1
    }
    /// 100% = ukuran asli (1 piksel gambar = 1 piksel layar).
    var zoomPercent: Int { Int((fitFactor * zoom * scale * 100).rounded()) }
    private var maxZoom: CGFloat { max(1, (Self.maxPercent / 100 / scale) / max(fitFactor, 0.0001)) }

    var displayRect: CGRect {
        EditorGeometry.displayRect(visible: visibleRect, in: canvasBounds, zoom: zoom, pan: pan)
    }

    /// Zoom ke `value` (kelipatan dari "pas"), titik `anchor` (kanvas) tetap di tempatnya; pusat bila nil.
    func setZoom(_ value: CGFloat, anchor: CGPoint? = nil) {
        guard canvasBounds.width > 0 else { return }
        let target = min(max(value, 1), maxZoom)
        guard abs(target - zoom) > 0.0001 else { return }
        let point = anchor ?? CGPoint(x: canvasBounds.midX, y: canvasBounds.midY)
        let result = EditorGeometry.zoomed(visible: visibleRect, bounds: canvasBounds, zoom: zoom, pan: pan, to: target, anchor: point)
        zoom = result.zoom
        pan = result.pan
        updatePreviewResolution()
    }

    func zoomIn(anchor: CGPoint? = nil) { setZoom(zoom * Self.zoomStep, anchor: anchor) }
    func zoomOut(anchor: CGPoint? = nil) { setZoom(zoom / Self.zoomStep, anchor: anchor) }
    func zoomToFit() { setZoom(1); pan = .zero }

    /// Ukuran asli (100%).
    func zoomToActualSize() {
        let actual = 1 / scale / max(fitFactor, 0.0001)
        setZoom(actual)
    }

    func panBy(_ delta: CGSize) {
        guard zoom > 1 else { return }
        let area = canvasBounds.insetBy(dx: EditorGeometry.canvasPadding, dy: EditorGeometry.canvasPadding).size
        let fit = EditorGeometry.displayRect(visible: visibleRect, in: canvasBounds)
        let size = CGSize(width: fit.width * zoom, height: fit.height * zoom)
        pan = EditorGeometry.clampedPan(CGSize(width: pan.width + delta.width, height: pan.height + delta.height), size: size, area: area)
    }

    /// Diperbesar: pratinjau memakai resolusi penuh supaya teks kecil tetap tajam; kembali ke versi kecil saat pas.
    private func updatePreviewResolution() {
        guard let source else { return }
        let needsFull = zoom > 1.01 && fitPreviewFactor != 1
        if needsFull, previewFactor != 1 {
            previewBase = source; previewFactor = 1; renderPreview()
        } else if !needsFull, previewFactor != fitPreviewFactor, let base = fitPreviewBase {
            previewBase = base; previewFactor = fitPreviewFactor; renderPreview()
        }
    }

    /// Alat aktif (atau goresan terpilih) yang memunculkan slider ukuran.
    var showsSizeControl: Bool {
        if tool == .pen || tool == .marker || tool == .privacy { return true }
        if let item = selection, state.strokeWidth(of: item) != nil { return true }
        return false
    }
    /// Pengali ukuran per alat (slider), terhadap ukuran default yang mengikuti ukuran gambar.
    @Published var penSize = 1.0
    @Published var markerSize = 1.0
    @Published var privacySize = 1.0
    enum TextLoad { case idle, loading, ready, empty, failed }
    @Published private(set) var textLoad = TextLoad.idle
    /// Kata yang boleh disalin, dalam piksel hasil crop (OCR dijalankan pada gambar yang sudah tersensor).
    @Published private(set) var words: [OCRWord] = []
    @Published var textRange: ClosedRange<Int>?
    /// Bingkai crop yang sedang diedit (piksel sumber); `nil` di luar alat Crop.
    @Published var cropDraft: CGRect?
    @Published var isConfirmingDiscard = false
    @Published private(set) var isSaving = false
    @Published private(set) var message: String?
    /// Naik setiap pengguna mencoba membuka snap lain saat ada perubahan (untuk mengedipkan jendela).
    @Published private(set) var flashCount = 0

    private(set) var source: CGImage?
    private var previewBase: CGImage?
    private var previewFactor: CGFloat = 1
    private var fitPreviewBase: CGImage?
    private var fitPreviewFactor: CGFloat = 1
    private var history: EditHistory<EditorState>
    private var previewGeneration = 0
    private var revision = 0
    private var wordsRevision = -1
    private var wordsTask: Task<Void, Never>?
    private var pendingCopyAll = false
    private var dragBase: EditorState?
    private var previewTask: Task<Void, Never>?
    private var messageTask: Task<Void, Never>?

    init(source: CGImage, mode: EditorSourceMode, scale: CGFloat, regions: [DetectedRegion],
         historyEntryID: UUID?, bakedCount: Int) {
        self.source = source
        self.mode = mode
        self.scale = max(scale, 1)
        self.historyEntryID = historyEntryID
        self.bakedCount = bakedCount
        let size = CGSize(width: source.width, height: source.height)
        let initial = EditorState(imageSize: size,
                                  autoRegions: mode == .live
                                      ? regions.enumerated().map { AutoRegionState(id: $0.offset, region: $0.element) }
                                      : [])
        state = initial
        history = EditHistory(initial)
        if let base = EditorRenderer.previewBase(of: source) {
            previewBase = base.image
            previewFactor = base.factor
            fitPreviewBase = base.image
            fitPreviewFactor = base.factor
        }
        Self.logger.notice("editor open mode=\(mode == .live ? "live" : "committed", privacy: .public) size=\(source.width, privacy: .public)x\(source.height, privacy: .public)")
        renderPreview()
    }

    var imageSize: CGSize { state.imageSize }
    /// Bagian gambar yang tampil: seluruhnya saat memotong, selain itu area crop.
    var visibleRect: CGRect {
        tool == .crop ? CGRect(origin: .zero, size: state.imageSize) : state.cropRect
    }
    var resultSize: CGSize { state.cropRect.size }
    var canFinish: Bool { true }

    // MARK: Pratinjau

    /// Render ulang pratinjau; hanya hasil terakhir yang dipakai.
    private func renderPreview() {
        previewGeneration += 1
        let generation = previewGeneration
        guard let base = previewBase else { return }
        // Mode committed tanpa kotak: pratinjau = basis, tanpa render.
        if state.autoRegions.isEmpty, state.redactions.isEmpty, state.privacyStrokes.isEmpty {
            previewImage = base
            return
        }
        let snapshot = state
        let factor = previewFactor
        previewTask?.cancel()
        previewTask = Task {
            try? await Task.sleep(nanoseconds: 30_000_000)
            guard !Task.isCancelled else { return }
            let image = await Task.detached(priority: .userInitiated) {
                EditorRenderer.render(base, state: snapshot, rectScale: factor, applyCrop: false)
            }.value
            guard generation == previewGeneration, let image else { return }
            previewImage = image
        }
    }

    // MARK: Aksi

    func toggleRegion(id: Int) {
        guard mode == .live, tool == .select, let index = state.autoRegions.firstIndex(where: { $0.id == id }) else { return }
        var next = state
        next.autoRegions[index].isRedacted.toggle()
        commit(next)
    }

    func selectTool(_ new: EditorTool) {
        guard new != tool else { return }
        endDrag()
        let old = tool
        if tool == .crop { applyCrop() }
        tool = new
        if new != .select { selection = nil }
        textRange = nil
        cropDraft = new == .crop ? state.cropRect : nil
        if new == .crop || old == .crop { zoomToFit() }   // area crop dan hasil crop beda; mulai dari tampilan pas
        // Salin Teks dan Sensor Teks membaca kata dengan aturan berbeda: ganti alat = baca ulang.
        if old.isTextTool != new.isTextTool || (old.isTextTool && old != new) { wordsRevision = -1 }
        if new.isTextTool { loadWords() }
        if new == .picker { loadSamplingImage() } else { dropSamplingImage() }
    }

    // MARK: Item buatan pengguna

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

    private func reject() { show(message: "Item limit reached (\(EditorLimits.maxItems))", for: 2) }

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

    private var lastNudge: Date?

    /// Panah keyboard: geser item terpilih 1 px (⇧ 10 px). Rangkaian tekan dalam 0,5 dtk = satu langkah undo.
    func nudgeSelection(dx: CGFloat, dy: CGFloat) {
        guard let item = selection else { return }
        let next = state.moving(item, by: CGSize(width: dx, height: dy))
        guard next != state else { return }
        if let last = lastNudge, Date().timeIntervalSince(last) < 0.5, dragBase != nil {
            state = next
            renderPreview()
        } else {
            beginDrag()
            state = next
            renderPreview()
        }
        hasChanges = true      // sebelum dituntaskan pun, menutup editor harus meminta konfirmasi
        lastNudge = Date()
        nudgeTask?.cancel()
        nudgeTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 500_000_000)
            guard !Task.isCancelled else { return }
            self?.endDrag()
        }
    }
    private var nudgeTask: Task<Void, Never>?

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

    /// Seret (pindah/ubah ukuran) tanpa satu langkah undo per gerakan: satu langkah di `endDrag`.
    func beginDrag() {
        endDrag()              // geser keyboard yang belum dituntaskan = langkah undo sendiri
        dragBase = state
    }

    func updateDrag(_ next: EditorState) {
        guard dragBase != nil, next != state else { return }
        state = next
        renderPreview()
    }

    /// Juga menuntaskan geser keyboard yang masih menunggu 0,5 dtk. Wajib sebelum setiap perubahan riwayat:
    /// tanpa ini `state` bisa kembali ke keadaan lama dan sensor hilang dari hasil akhir.
    func endDrag() {
        nudgeTask?.cancel()
        nudgeTask = nil
        guard let base = dragBase else { return }
        dragBase = nil
        guard state != base else { hasChanges = history.hasChanges; return }
        let final = state
        state = base           // `history.present` masih base; push lalu sinkron
        commit(final)
    }

    // MARK: Salin teks

    /// OCR pada gambar yang sudah tersensor + crop, jadi teks tersensor tidak pernah terbaca.
    func loadWords() {
        guard let source, wordsRevision != revision else { return }
        wordsRevision = revision
        textLoad = .loading
        words = []
        textRange = nil
        wordsTask?.cancel()
        let snapshot = state
        // Sensor Teks perlu semua kata yang terbaca; filter pola sensitif hanya untuk menyalin.
        let mode: EditorSourceMode = tool == .textBlur ? .live : mode
        let currentRevision = revision
        wordsTask = Task {
            let result: [OCRWord]? = await Task.detached(priority: .userInitiated) {
                guard let image = EditorRenderer.render(source, state: snapshot, applyCrop: true) else { return nil }
                guard let found = try? await TextRecognizer.recognizeWords(in: image, timeout: 8) else { return nil }
                let covered = snapshot.coveredRectsRelativeToCrop()
                return TextExtraction.copyable(words: found, redactions: covered, mode: mode)
            }.value
            guard !Task.isCancelled, currentRevision == revision else { return }
            if let result {
                words = result
                textLoad = result.isEmpty ? .empty : .ready
                if pendingCopyAll { pendingCopyAll = false; copyText(all: true) }
            } else {
                textLoad = .failed
                pendingCopyAll = false
            }
        }
    }

    /// Kotak kata dalam piksel gambar sumber.
    func sourceRect(ofWord index: Int) -> CGRect {
        guard words.indices.contains(index) else { return .null }
        return words[index].rect.offsetBy(dx: state.cropRect.minX, dy: state.cropRect.minY)
    }

    /// Menyalin kata terpilih (atau semuanya) sebagai teks biasa. Mengembalikan jumlah kata.
    @discardableResult
    func copyText(all: Bool = false) -> Int {
        let chosen: [OCRWord]
        if !all, let range = textRange, range.upperBound < words.count { chosen = Array(words[range]) } else { chosen = words }
        guard !chosen.isEmpty else { show(message: textLoad == .loading ? "Still reading text…" : "No text to copy"); return 0 }
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(TextExtraction.text(from: chosen), forType: .string)
        show(message: "Copied \(chosen.count) word\(chosen.count == 1 ? "" : "s")")
        return chosen.count
    }

    /// Sensor Teks: menyensor kata terpilih (satu kotak per baris) dengan gaya aktif, satu langkah undo.
    func blurSelectedWords() {
        guard let range = textRange, range.upperBound < words.count else { return }
        let rects = TextExtraction.lineRects(words: words, range: range, origin: state.cropRect.origin)
        let count = range.count
        guard let next = state.addingRedactions(rects, style: redactStyle) else {
            if state.isAtItemLimit || state.itemCount + rects.count > EditorLimits.maxItems { reject() }
            return
        }
        textRange = nil
        commit(next)
        show(message: "Redacted \(count) word\(count == 1 ? "" : "s")")
    }

    /// `⇧B`: gaya sensor berikutnya (Blur → Pixelate → Solid Bar).
    func cycleStyle() {
        let all = RedactionStyle.allCases
        let next = all[((all.firstIndex(of: redactStyle) ?? 0) + 1) % all.count]
        setStyle(next)
    }

    /// `⇧⌘C` dari alat mana pun: salin semua teks yang boleh disalin (membaca dulu bila perlu).
    func copyAllText() {
        if tool.isTextTool, textLoad == .ready || textLoad == .empty { copyText(all: true); return }
        pendingCopyAll = true
        show(message: "Reading text…")
        if tool.isTextTool { wordsRevision = -1; loadWords() } else { selectTool(.text) }
    }

    // MARK: Pipet

    /// Sampel diambil dari hasil render tersensor, bukan sumber asli: area tersensor memberi warna hasil sensor.
    private func loadSamplingImage() {
        guard let source, samplingRevision != revision else { return }
        samplingRevision = revision
        samplingImage = nil
        samplingTask?.cancel()
        let snapshot = state
        let currentRevision = revision
        samplingTask = Task {
            let image = await Task.detached(priority: .userInitiated) {
                EditorRenderer.render(source, state: snapshot, applyCrop: true, drawsAnnotations: true)
            }.value
            guard !Task.isCancelled, currentRevision == revision, tool == .picker else { return }
            samplingImage = image
            objectWillChange.send()
        }
    }

    /// Hanya menerbitkan perubahan nyata, supaya kanvas tidak menggambar ulang tanpa henti.
    private func setHover(_ color: RGB8?) { if hoverColor != color { hoverColor = color } }

    private func dropSamplingImage() {
        samplingTask?.cancel()
        samplingImage = nil
        samplingRevision = -1
        setHover(nil)
    }

    /// Kisi 9×9 di sekitar titik (piksel gambar sumber); memperbarui `hoverColor`. `nil` di luar gambar atau belum siap.
    func loupe(at point: CGPoint?) -> CGImage? {
        guard let image = samplingImage, let point else { setHover(nil); return nil }
        let x = Int((point.x - state.cropRect.minX).rounded(.down)), y = Int((point.y - state.cropRect.minY).rounded(.down))
        guard x >= 0, y >= 0, x < image.width, y < image.height else { setHover(nil); return nil }
        let grid = PixelSampler.grid(in: image, x: x, y: y, radius: 4)
        setHover(grid[4 * 9 + 4])
        return PixelSampler.loupeImage(from: grid, side: 9)
    }

    /// Menyalin warna di bawah kursor sebagai teks (`#RRGGBB` atau `rgb(r, g, b)`).
    func copyPickedColor() {
        guard let color = hoverColor else { show(message: samplingImage == nil ? "Still reading pixels…" : "Move over the image"); return }
        let text = pickerFormat.text(for: color)
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
        show(message: "Copied \(text) ✓")
    }

    func selectAllText() { if !words.isEmpty { textRange = 0...(words.count - 1) } }

    /// Menerapkan bingkai crop sebagai satu langkah undo.
    func applyCrop() {
        guard let draft = cropDraft else { return }
        cropDraft = nil
        var next = state
        next.cropRect = EditorGeometry.pixelCrop(draft, in: state.imageSize)
        if next.cropRect.isEmpty { return }
        commit(next)
    }

    /// `Esc` di alat Crop: kembali ke crop sebelumnya dan ke alat Select.
    func cancelCrop() {
        cropDraft = nil
        tool = .select
    }

    func undo() {
        // Di alat Crop, ⌘Z pertama membatalkan perubahan bingkai yang belum diterapkan.
        if tool == .crop, let draft = cropDraft, draft != state.cropRect {
            cropDraft = state.cropRect
            return
        }
        endDrag()
        guard history.undo() else { return }
        sync()
        if tool == .crop { cropDraft = state.cropRect }
    }

    func redo() {
        endDrag()
        guard history.redo() else { return }
        sync()
        if tool == .crop { cropDraft = state.cropRect }
    }

    /// Setelah riwayat membuat entri baru (yang lama sudah hilang), simpan berikutnya menimpa yang baru.
    func adopt(historyEntryID id: UUID?) { historyEntryID = id }

    private func commit(_ next: EditorState) {
        endDrag()
        guard history.push(next) else { return }
        sync()
    }

    private func sync() {
        revision += 1
        if let item = selection, state.bounds(of: item) == nil, history.present.bounds(of: item) == nil { selection = nil }
        state = history.present
        canUndo = history.canUndo
        canRedo = history.canRedo
        hasChanges = history.hasChanges
        renderPreview()
        if tool.isTextTool { loadWords() } else { textLoad = .idle; wordsRevision = -1 }
        if tool == .picker { loadSamplingImage() }
    }

    func flash() { flashCount += 1 }

    func show(message text: String, for seconds: Double = 1.4) {
        message = text
        messageTask?.cancel()
        messageTask = Task {
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            guard !Task.isCancelled else { return }
            message = nil
        }
    }

    // MARK: Hasil akhir

    struct Output: Sendable {
        let payload: PasteboardWriter.Payload
        let redactionCount: Int
        let isCropped: Bool
    }

    /// Render resolusi penuh dengan semua sensor aktif. `nil` bila gagal (tidak pernah memberi gambar asli).
    func renderFinal() async -> Output? {
        guard let source, !isSaving else { return nil }
        if tool == .crop { applyCrop() }
        endDrag()
        isSaving = true
        defer { isSaving = false }
        let snapshot = state
        let scale = scale
        let baked = mode == .committed ? bakedCount : 0
        let payload: PasteboardWriter.Payload? = await Task.detached(priority: .userInitiated) {
            guard let image = EditorRenderer.render(source, state: snapshot, applyCrop: true, drawsAnnotations: true) else { return nil }
            return PasteboardWriter.encode(image, scale: scale)
        }.value
        guard let payload else { return nil }
        Self.logger.notice("editor done redactions=\(snapshot.activeRedactionCount, privacy: .public) annotations=\(snapshot.annotations.count, privacy: .public) crop=\(snapshot.isCropped ? 1 : 0, privacy: .public)")
        return Output(payload: payload, redactionCount: snapshot.activeRedactionCount + baked, isCropped: snapshot.isCropped)
    }

    /// Melepas semua gambar dan keadaan. Dipanggil saat editor ditutup.
    func release() {
        nudgeTask?.cancel()
        dragBase = nil
        previewTask?.cancel()
        messageTask?.cancel()
        wordsTask?.cancel()
        words = []
        dropSamplingImage()
        source = nil
        previewBase = nil
        fitPreviewBase = nil
        previewImage = nil
        cropDraft = nil
    }
}
