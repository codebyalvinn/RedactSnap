import Combine
import CoreGraphics
import Foundation

/// Isi satu HUD. Memegang gambar asli hanya selama HUD-nya hidup.
@MainActor
final class HUDModel: ObservableObject {
    @Published private(set) var status: HUDStatus
    @Published private(set) var image: CGImage?
    @Published private(set) var regions: [DetectedRegion]
    /// Naik setiap clipboard ditulis ulang, untuk mengedipkan header.
    @Published private(set) var copyCount = 0
    /// Pratinjau disembunyikan selagi transisi membawanya ke jendela.
    @Published var isPreviewHidden = false
    /// Ringkas secara default; membesar saat kursor di atas HUD (untuk mengoreksi kotak dan menambah blur).
    @Published var isExpanded = false

    private var original: CGImage?
    private let scale: CGFloat
    private let write: (PasteboardWriter.Payload) -> Bool
    /// Keadaan yang saat ini benar-benar ada di clipboard.
    private var committedRegions: [DetectedRegion]
    private var committedPNG: Data?
    private var revision = 0
    private var committedRevision = 0
    private var isSuperseded = false
    /// Dipanggil setelah toggle berhasil ditulis ke clipboard (untuk menyamakan Snap Clipboard).
    var onCommit: ((PasteboardWriter.Payload, RedactionOutcome) -> Void)?
    private(set) var renderTask: Task<Void, Never>?
    /// Entri riwayat milik gambar ini (dipasang AppDelegate), supaya editor menimpa entri yang sama.
    var historyEntryID: UUID?
    /// App asal tangkapan (dipasang AppDelegate).
    var sourceApp: String?

    /// Edit tersedia bila gambar asli masih ada, tidak sedang merender toggle, dan cukup kecil.
    var canEdit: Bool {
        guard let original, revision == committedRevision else { return false }
        switch status {
        case .done, .unreadable: break
        case .preparing, .failed: return false
        }
        return EditorLimits.canEdit(pixelWidth: original.width, pixelHeight: original.height)
    }

    /// Serah terima ke editor: gambar asli + kotak pindah (bukan disalin); HUD tidak memegangnya lagi.
    func handOffToEditor() -> EditorHandoff? {
        guard canEdit, let original else { return nil }
        let handoff = EditorHandoff(original: original, regions: regions, scale: scale, historyEntryID: historyEntryID,
                                    isTextUnreadable: status == .unreadable, sourceApp: sourceApp)
        supersede()
        renderTask?.cancel()
        self.original = nil
        image = nil
        regions = []
        committedRegions = []
        committedPNG = nil
        return handoff
    }

    /// Status tanpa gambar (menyiapkan atau gagal).
    init(status: HUDStatus) {
        self.status = status
        original = nil
        scale = 1
        write = { _ in false }
        regions = []
        committedRegions = []
    }

    /// OCR gagal: gambar asli ditahan hanya agar bisa disensor manual di editor. Tidak ditampilkan,
    /// tidak disalin, dan tidak bisa di-drag; dilepas bersama HUD.
    init(unreadable original: CGImage, scale: CGFloat) {
        status = .unreadable
        self.original = original
        self.scale = scale
        write = { _ in false }
        regions = []
        committedRegions = []
    }

    init(result: RedactionResult, write: @escaping (PasteboardWriter.Payload) -> Bool) {
        status = .done(result.outcome)
        image = result.image
        regions = result.regions
        committedRegions = result.regions
        committedPNG = result.payload.png
        original = result.original
        scale = result.scale
        self.write = write
    }

    /// Isi drag-out: hanya bila pratinjau, kotak, dan clipboard sudah sama. Selama render
    /// berjalan hasilnya `nil`, agar gambar lama yang belum disensor tidak ikut terbawa.
    var dragContent: (png: Data, preview: CGImage)? {
        guard revision == committedRevision, let committedPNG, let image else { return nil }
        return (committedPNG, image)
    }

    /// Redaksi baru dimulai: render yang masih berjalan tidak boleh menimpa clipboard.
    func supersede() {
        isSuperseded = true
    }

    func toggle(_ index: Int) {
        guard let original, regions.indices.contains(index) else { return }
        regions[index].isRedacted.toggle()
        revision += 1
        let current = revision
        let snapshot = regions
        let scale = scale
        // `self` sengaja ditahan: klik lalu langsung tutup HUD tetap harus sampai ke clipboard.
        renderTask = Task {
            let result = try? await Task.detached(priority: .userInitiated) {
                try RedactionPipeline.compose(original, regions: snapshot, scale: scale)
            }.value
            // Hanya klik terakhir yang menulis.
            guard current == revision, !isSuperseded else { return }
            if let result, write(result.payload) {
                committedRegions = snapshot
                committedPNG = result.payload.png
                committedRevision = current
                image = result.image
                status = .done(result.outcome)
                copyCount += 1
                onCommit?(result.payload, result.outcome)
            } else {
                regions = committedRegions
                committedRevision = current
                status = .failed
            }
        }
    }
}
