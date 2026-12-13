/// Satu temuan di dalam sebuah baris teks.
struct SensitiveMatch: Equatable {
    let category: SensitiveCategory
    let range: Range<String.Index>
}
