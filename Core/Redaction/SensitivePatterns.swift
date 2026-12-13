import Foundation

/// Deteksi pola sensitif pada satu baris teks. Murni, 100% lokal.
enum SensitivePatterns {
    /// Temuan terurut posisi dan tidak tumpang tindih.
    static func matches(in text: String) -> [SensitiveMatch] {
        var found: [SensitiveMatch] = []
        for category in SensitiveCategory.allCases {
            for range in ranges(of: category, in: text) where !found.contains(where: { $0.range.overlaps(range) }) {
                found.append(SensitiveMatch(category: category, range: range))
            }
        }
        return found.sorted { $0.range.lowerBound < $1.range.lowerBound }
    }

    /// Validasi Luhn untuk deretan digit.
    static func passesLuhn(_ digits: String) -> Bool {
        let values = digits.compactMap(\.wholeNumberValue)
        guard !values.isEmpty, values.count == digits.count else { return false }
        let sum = values.reversed().enumerated().reduce(0) { total, item in
            let doubled = item.offset % 2 == 1 ? item.element * 2 : item.element
            return total + (doubled > 9 ? doubled - 9 : doubled)
        }
        return sum % 10 == 0
    }

    // MARK: - Pola

    private static let email = regex(#"[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,64}"#)
    private static let prefixedKey = regex(#"(?<![A-Za-z0-9])(?:(?:sk-|ghp_|glpat-|xoxb-)[A-Za-z0-9_-]{8,}|AKIA[0-9A-Z]{12,})"#)
    /// Hanya tokennya (grup 1) yang disensor, bukan kata "Bearer".
    private static let bearer = regex(#"\bBearer\s+([A-Za-z0-9._~+/=-]{8,})"#)
    private static let longToken = regex(#"(?<![A-Za-z0-9_+=-])[A-Za-z0-9_+=-]{24,}(?![A-Za-z0-9_+=-])"#)
    private static let digitGroups = regex(#"(?<![A-Za-z0-9])\d+(?:[ -]\d+)*(?![A-Za-z0-9])"#)
    private static let ipv4 = regex(#"(?<![\d.])(?:\d{1,3}\.){3}\d{1,3}(?!\.?\d)"#)
    private static let phone = regex(
        #"(?<![\w.+-])(?:(?:\+\d{1,3}|\(\d{2,4}\)|0\d{2,3})(?:[ .()-]{0,2}\d){5,13}|\d{3}-\d{3}-\d{4})(?!\w)"#
    )

    private static func regex(_ pattern: String) -> NSRegularExpression? {
        do {
            return try NSRegularExpression(pattern: pattern)
        } catch {
            assertionFailure("Pola regex tidak valid")
            return nil
        }
    }

    private static func ranges(
        _ expression: NSRegularExpression?,
        in text: String,
        group: Int = 0
    ) -> [Range<String.Index>] {
        guard let expression else { return [] }
        let whole = NSRange(text.startIndex..., in: text)
        return expression.matches(in: text, range: whole).compactMap { Range($0.range(at: group), in: text) }
    }

    private static func ranges(of category: SensitiveCategory, in text: String) -> [Range<String.Index>] {
        switch category {
        case .email:
            return ranges(email, in: text)
        case .apiKey:
            return ranges(prefixedKey, in: text)
                + ranges(bearer, in: text, group: 1)
                + ranges(longToken, in: text).filter { looksRandom(text[$0]) }
        case .card:
            return ranges(digitGroups, in: text).flatMap { cardRanges(in: text, within: $0) }
        case .ipv4:
            return ranges(ipv4, in: text).filter { range in
                text[range].split(separator: ".").allSatisfy { (Int($0) ?? 256) <= 255 }
            }
        case .phone:
            return ranges(phone, in: text).filter { (9...15).contains(text[$0].filter(\.isNumber).count) }
        }
    }

    /// Kartu 13–19 digit di dalam deretan kelompok angka. Dicari per kelompok agar
    /// angka tetangga (mis. CVV "… 1111 123") tidak menggagalkan Luhn.
    private static func cardRanges(in text: String, within run: Range<String.Index>) -> [Range<String.Index>] {
        let groups = text[run].split(whereSeparator: { $0 == " " || $0 == "-" })
        var result: [Range<String.Index>] = []
        var start = 0
        while start < groups.count {
            var matchedEnd: Int?
            for end in stride(from: groups.count - 1, through: start, by: -1) {
                let digits = groups[start...end].joined()
                if (13...19).contains(digits.count), Set(digits).count > 1, passesLuhn(digits) {
                    matchedEnd = end
                    break
                }
            }
            if let matchedEnd {
                result.append(groups[start].startIndex..<groups[matchedEnd].endIndex)
                start = matchedEnd + 1
            } else {
                start += 1
            }
        }
        return result
    }

    /// Heuristik token acak: ada huruf dan angka, entropi ≥ 3,5 bit/karakter,
    /// dan bukan slug yang tiap bagiannya murni huruf atau murni angka.
    private static func looksRandom(_ token: Substring) -> Bool {
        guard token.contains(where: \.isLetter), token.contains(where: \.isNumber) else { return false }
        let parts = token.split(whereSeparator: { $0 == "-" || $0 == "_" })
        if parts.count > 1, parts.allSatisfy({ $0.allSatisfy(\.isLetter) || $0.allSatisfy(\.isNumber) }) {
            return false
        }
        let counts = token.reduce(into: [Character: Int]()) { $0[$1, default: 0] += 1 }
        let length = Double(token.count)
        let entropy = counts.values.reduce(0.0) { sum, count in
            let p = Double(count) / length
            return sum - p * log2(p)
        }
        return entropy >= 3.5
    }
}
