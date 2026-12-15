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
    private var history: EditHistory<EditorState>
    private var previewGeneration = 0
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
        if state.autoRegions.isEmpty {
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
        if tool == .crop { applyCrop() }
        tool = new
        cropDraft = new == .crop ? state.cropRect : nil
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
        guard history.undo() else { return }
        sync()
        if tool == .crop { cropDraft = state.cropRect }
    }

    func redo() {
        guard history.redo() else { return }
        sync()
        if tool == .crop { cropDraft = state.cropRect }
    }

    /// Setelah riwayat membuat entri baru (yang lama sudah hilang), simpan berikutnya menimpa yang baru.
    func adopt(historyEntryID id: UUID?) { historyEntryID = id }

    private func commit(_ next: EditorState) {
        guard history.push(next) else { return }
        sync()
    }

    private func sync() {
        state = history.present
        canUndo = history.canUndo
        canRedo = history.canRedo
        hasChanges = history.hasChanges
        renderPreview()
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
        isSaving = true
        defer { isSaving = false }
        let snapshot = state
        let scale = scale
        let baked = mode == .committed ? bakedCount : 0
        let payload: PasteboardWriter.Payload? = await Task.detached(priority: .userInitiated) {
            guard let image = EditorRenderer.render(source, state: snapshot, applyCrop: true) else { return nil }
            return PasteboardWriter.encode(image, scale: scale)
        }.value
        guard let payload else { return nil }
        Self.logger.notice("editor done redactions=\(snapshot.activeRedactionCount, privacy: .public) annotations=\(snapshot.annotations.count, privacy: .public) crop=\(snapshot.isCropped ? 1 : 0, privacy: .public)")
        return Output(payload: payload, redactionCount: snapshot.activeRedactionCount + baked, isCropped: snapshot.isCropped)
    }

    /// Melepas semua gambar dan keadaan. Dipanggil saat editor ditutup.
    func release() {
        previewTask?.cancel()
        messageTask?.cancel()
        source = nil
        previewBase = nil
        previewImage = nil
        cropDraft = nil
    }
}
