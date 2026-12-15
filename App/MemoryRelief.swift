import Darwin
import Foundation

/// Mengembalikan halaman malloc yang sudah bebas ke sistem setelah jendela berisi gambar ditutup,
/// supaya RAM idle tidak menyimpan sisa fragmentasi (anggaran < 50 MB, CLAUDE.md §1.3).
enum MemoryRelief {
    static func trim(after delay: Double = 1) {
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + delay) {
            _ = malloc_zone_pressure_relief(nil, 0)
        }
    }
}
