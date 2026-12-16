import CoreGraphics
import Foundation

/// Menyusun teks yang boleh disalin dari kata hasil OCR. Murni, tanpa UI (EDITOR-SPEC §4.3).
enum TextExtraction {
    static let padding: CGFloat = 2

    /// Urutan baca: baris atas → bawah, kiri → kanan di dalam baris.
    static func readingOrder(_ words: [OCRWord]) -> [OCRWord] {
        words.sorted {
            if $0.line != $1.line { return $0.line < $1.line }
            return $0.rect.minX < $1.rect.minX
        }
    }

    /// Kata yang boleh disalin: tidak beririsan (setelah diperluas 2 px) dengan kotak sensor mana pun
    /// dan, di mode `committed`, tidak cocok pola sensitif (sisa yang lolos dari blur lama).
    static func copyable(words: [OCRWord], redactions: [CGRect], mode: EditorSourceMode) -> [OCRWord] {
        let ordered = readingOrder(words)
        let sensitive = mode == .committed ? sensitiveIndices(in: ordered) : []
        return ordered.enumerated().filter { index, word in
            let box = word.rect.insetBy(dx: -padding, dy: -padding)
            if redactions.contains(where: { $0.intersects(box) }) { return false }
            return !sensitive.contains(index)
        }.map(\.element)
    }

    /// Kata yang menjadi bagian temuan, diperiksa per kata dan per baris utuh: kartu atau telepon
    /// berspasi terpecah menjadi beberapa kata yang masing-masing tampak aman.
    private static func sensitiveIndices(in words: [OCRWord]) -> Set<Int> {
        var found = Set(words.indices.filter { !SensitivePatterns.matches(in: words[$0].text).isEmpty })
        for (_, indices) in Dictionary(grouping: words.indices, by: { words[$0].line }) {
            var text = ""
            var spans: [(index: Int, start: Int, end: Int)] = []
            for index in indices.sorted() {
                if !text.isEmpty { text += " " }
                let start = text.count
                text += words[index].text
                spans.append((index, start, text.count))
            }
            for match in SensitivePatterns.matches(in: text) {
                let start = text.distance(from: text.startIndex, to: match.range.lowerBound)
                let end = text.distance(from: text.startIndex, to: match.range.upperBound)
                spans.filter { $0.start < end && $0.end > start }.forEach { found.insert($0.index) }
            }
        }
        return found
    }

    /// Satu baris per baris OCR, kata dipisah satu spasi.
    static func text(from words: [OCRWord]) -> String {
        var lines: [[String]] = []
        var currentLine: Int?
        for word in words {
            if word.line != currentLine { lines.append([]); currentLine = word.line }
            lines[lines.count - 1].append(word.text)
        }
        return lines.map { $0.joined(separator: " ") }.joined(separator: "\n")
    }

    /// Kata di bawah `point`, atau yang terdekat pada baris yang sama (toleransi horizontal kecil).
    static func index(at point: CGPoint, in words: [OCRWord], slack: CGFloat = 6) -> Int? {
        words.firstIndex { $0.rect.insetBy(dx: -slack, dy: -slack).contains(point) }
    }

    /// Kotak sensor untuk kata terpilih: satu kotak per baris (kata bersebelahan menyatu tanpa celah),
    /// diperluas `padding` px. `words` dalam koordinat gambar yang di-OCR; hasil digeser oleh `origin`
    /// (mis. pojok crop) ke koordinat gambar sumber.
    static func lineRects(words: [OCRWord], range: ClosedRange<Int>, origin: CGPoint = .zero,
                          padding: CGFloat = padding) -> [CGRect] {
        guard range.lowerBound >= 0, range.upperBound < words.count else { return [] }
        var byLine: [Int: CGRect] = [:]
        var order: [Int] = []
        for word in words[range] {
            if let existing = byLine[word.line] { byLine[word.line] = existing.union(word.rect) }
            else { byLine[word.line] = word.rect; order.append(word.line) }
        }
        return order.compactMap { byLine[$0] }.map {
            $0.insetBy(dx: -padding, dy: -padding).offsetBy(dx: origin.x, dy: origin.y)
        }
    }
}
