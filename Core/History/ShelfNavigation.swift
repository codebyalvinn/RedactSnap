import CoreGraphics
import Foundation

/// Logika murni Snap Shelf: pemilihan kartu dan konversi roda mouse.
enum ShelfNavigation {
    enum Direction { case previous, next }

    /// Kartu terpilih setelah ← / →. Tanpa pilihan, mulai dari kartu pertama. Berhenti di ujung.
    static func move(from current: UUID?, in ids: [UUID], _ direction: Direction) -> UUID? {
        guard !ids.isEmpty else { return nil }
        guard let current, let index = ids.firstIndex(of: current) else { return ids[0] }
        switch direction {
        case .previous: return ids[max(index - 1, 0)]
        case .next: return ids[min(index + 1, ids.count - 1)]
        }
    }

    /// Pilihan setelah `id` dihapus: tetangga berikutnya, kalau tidak ada yang sebelumnya.
    static func selection(afterRemoving id: UUID, from ids: [UUID]) -> UUID? {
        guard let index = ids.firstIndex(of: id) else { return nil }
        let rest = ids.filter { $0 != id }
        guard !rest.isEmpty else { return nil }
        return rest[min(index, rest.count - 1)]
    }

    /// Pilihan setelah daftar berubah (hapus massal, undo, kedaluwarsa): pertahankan bila masih ada.
    static func reconcile(_ current: UUID?, with ids: [UUID]) -> UUID? {
        guard let current, ids.contains(current) else { return nil }
        return current
    }

    /// Roda mouse biasa (vertikal) menggeser shelf ke samping; trackpad yang sudah horizontal dibiarkan.
    /// Mengembalikan jarak geser horizontal (positif = konten bergeser ke kiri), atau `nil` bila bukan urusan kita.
    static func horizontalScroll(deltaX: CGFloat, deltaY: CGFloat, precise: Bool) -> CGFloat? {
        guard abs(deltaY) > abs(deltaX) else { return nil }
        return -deltaY * (precise ? 1 : 10)
    }
}
