import AppKit
import Combine
import ImageIO

/// Isi Recall HUD: menelusuri riwayat dari yang terbaru. Hanya gambar yang sedang tampil yang dimuat penuh.
@MainActor
final class RecallModel: ObservableObject {
    let history: SnapHistory
    @Published private(set) var ids: [UUID]
    @Published private(set) var index = 0
    @Published private(set) var image: CGImage?
    @Published private(set) var card: SnapCard?
    @Published private(set) var copyCount = 0
    private var loadTask: Task<Void, Never>?

    init(history: SnapHistory) {
        self.history = history
        ids = history.entries.map(\.id)
    }

    var isEmpty: Bool { ids.isEmpty }
    var currentID: UUID? { ids.indices.contains(index) ? ids[index] : nil }
    var entry: SnapEntry? { currentID.flatMap { id in history.entries.first { $0.id == id } } }
    var positionText: String { "\(index + 1) / \(ids.count)" }

    func load() {
        loadTask?.cancel()
        guard let id = currentID else { image = nil; card = nil; return }
        let history = history
        loadTask = Task {
            async let card = history.card(for: id)
            let png = history.pngData(for: id)
            let full = png.flatMap { data -> CGImage? in
                guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
                return CGImageSourceCreateImageAtIndex(source, 0, nil)
            }
            let info = await card
            guard !Task.isCancelled else { return }
            self.card = info
            self.image = full
        }
    }

    func move(_ direction: ShelfNavigation.Direction) {
        guard !ids.isEmpty else { return }
        let next = direction == .next ? min(index + 1, ids.count - 1) : max(index - 1, 0)
        guard next != index else { return }
        index = next
        load()
    }

    func copy() {
        guard let id = currentID, history.copy(id) else { return }
        copyCount += 1
    }

    /// Hapus entri yang tampil (bisa di-undo dari shelf). Pindah ke tetangganya.
    func delete() {
        guard let id = currentID else { return }
        history.remove(id)
        ids.removeAll { $0 == id }
        index = min(index, max(ids.count - 1, 0))
        load()
    }

    func release() {
        loadTask?.cancel()
        image = nil
        card = nil
    }
}
