import Foundation

/// Penanda isi potret shelf: sama = potret penutupan terakhir boleh dipakai untuk membuka. Murni.
enum ShelfSnapshotSignature {
    /// Label kartu memuat umur dalam menit, jadi potret berlaku paling lama sampai menit berganti.
    static func make(ids: [UUID], date: Date, appearance: String, size: CGSize) -> String {
        let minute = Int(date.timeIntervalSince1970 / 60)
        return "\(ids.map(\.uuidString).joined(separator: ","))|\(minute)|\(appearance)|\(Int(size.width))x\(Int(size.height))"
    }
}
