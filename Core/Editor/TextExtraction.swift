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
        readingOrder(words).filter { word in
            let box = word.rect.insetBy(dx: -padding, dy: -padding)
            if redactions.contains(where: { $0.intersects(box) }) { return false }
            if mode == .committed, !SensitivePatterns.matches(in: word.text).isEmpty { return false }
            return true
        }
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

    static func copyableText(words: [OCRWord], redactions: [CGRect], mode: EditorSourceMode) -> String {
        text(from: copyable(words: words, redactions: redactions, mode: mode))
    }

    /// Kata di bawah `point`, atau yang terdekat pada baris yang sama (toleransi horizontal kecil).
    static func index(at point: CGPoint, in words: [OCRWord], slack: CGFloat = 6) -> Int? {
        words.firstIndex { $0.rect.insetBy(dx: -slack, dy: -slack).contains(point) }
    }
}
