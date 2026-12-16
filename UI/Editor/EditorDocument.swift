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
    /// OCR gagal saat capture: wajib ada sensor manual sebelum hasilnya boleh disalin.
    let isTextUnreadable: Bool
    /// App asal (mode `live`); dipakai bila Done membuat entri riwayat baru.
    var sourceApp: String?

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
    @Published var hoverColor: RGB8?
    /// Render resolusi penuh + crop (dengan sensor dan anotasi) yang dibaca pipet; hanya ada saat alat Pipet aktif.
    var samplingImage: CGImage?
    var samplingRevision = -1
    var samplingTask: Task<Void, Never>?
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

    private var fitFactor: CGFloat {
        let fit = EditorGeometry.displayRect(visible: visibleRect, in: canvasBounds)
        return visibleRect.width > 0 ? fit.width / visibleRect.width : 1
    }
    /// 100% = ukuran asli (1 piksel gambar = 1 piksel layar).
    var zoomPercent: Int { EditorZoom.percent(zoom: zoom, fit: fitFactor, scale: scale) }

    var displayRect: CGRect {
        EditorGeometry.displayRect(visible: visibleRect, in: canvasBounds, zoom: zoom, pan: pan)
    }

    /// Zoom ke `value` (kelipatan dari "pas"), titik `anchor` (kanvas) tetap di tempatnya; pusat bila nil.
    func setZoom(_ value: CGFloat, anchor: CGPoint? = nil) {
        guard canvasBounds.width > 0 else { return }
        let target = EditorZoom.clamped(value, fit: fitFactor, scale: scale)
        guard abs(target - zoom) > 0.0001 else { return }
        let point = anchor ?? CGPoint(x: canvasBounds.midX, y: canvasBounds.midY)
        let result = EditorGeometry.zoomed(visible: visibleRect, bounds: canvasBounds, zoom: zoom, pan: pan, to: target, anchor: point)
        zoom = result.zoom
        pan = result.pan
        updatePreviewResolution()
    }

    func zoomIn(anchor: CGPoint? = nil) { setZoom(zoom * EditorZoom.step, anchor: anchor) }
    func zoomOut(anchor: CGPoint? = nil) { setZoom(zoom / EditorZoom.step, anchor: anchor) }
    func zoomToFit() { setZoom(1); pan = .zero }

    /// Ukuran asli (100%).
    func zoomToActualSize() { setZoom(EditorZoom.actualSizeZoom(fit: fitFactor, scale: scale)) }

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
    @Published var textLoad = TextLoad.idle
    /// Kata yang boleh disalin, dalam piksel hasil crop (OCR dijalankan pada gambar yang sudah tersensor).
    @Published var words: [OCRWord] = []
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
    var revision = 0
    var wordsRevision = -1
    var wordsTask: Task<Void, Never>?
    var pendingCopyAll = false
    private var dragBase: EditorState?
    private var previewTask: Task<Void, Never>?
    private var messageTask: Task<Void, Never>?

    init(source: CGImage, mode: EditorSourceMode, scale: CGFloat, regions: [DetectedRegion],
         historyEntryID: UUID?, bakedCount: Int, isTextUnreadable: Bool = false) {
        self.isTextUnreadable = isTextUnreadable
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
    /// Done dan ⌘C. Tanpa OCR, gambar yang belum disensor sama sekali tidak boleh keluar.
    var canFinish: Bool { !isTextUnreadable || state.activeRedactionCount > 0 }
    var canCopyText: Bool { !isTextUnreadable }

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
        if new == .text, !canCopyText { return show(message: "Text couldn't be read", for: 2) }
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

    var isDragging: Bool { dragBase != nil }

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

    func commit(_ next: EditorState) {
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
        guard canFinish else { return nil }      // sesudah crop: sensor di luar crop tidak dihitung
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
