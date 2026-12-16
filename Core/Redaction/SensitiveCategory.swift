/// Lima kategori data sensitif v1.0. Urutan = prioritas saat dua pola tumpang tindih.
enum SensitiveCategory: CaseIterable, Sendable {
    case email
    case apiKey
    case card
    case ipv4
    case phone

    /// Nama untuk VoiceOver (jenis temuan, bukan isinya).
    var title: String {
        switch self {
        case .email: return "email"
        case .apiKey: return "API key"
        case .card: return "card number"
        case .ipv4: return "IP address"
        case .phone: return "phone number"
        }
    }
}
