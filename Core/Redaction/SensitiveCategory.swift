/// Lima kategori data sensitif v1.0. Urutan = prioritas saat dua pola tumpang tindih.
enum SensitiveCategory: CaseIterable, Sendable {
    case email
    case apiKey
    case card
    case ipv4
    case phone
}
