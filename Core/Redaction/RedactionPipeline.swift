import CoreGraphics
import Foundation

/// OCR → cocokkan pola → blur → encode. Berjalan di background; tidak menyimpan apa pun.
enum RedactionPipeline {
    static func redact(_ image: CGImage, scale: CGFloat, timeout: TimeInterval = 3) async throws -> RedactionResult {
        let regions: [DetectedRegion]
        #if DEBUG
        // Uji jalur OCR gagal di app nyata.
        if ProcessInfo.processInfo.environment["RS_FAIL_OCR"] != nil { throw RedactionError.unreadable }
        #endif
        do {
            regions = try await TextRecognizer.recognize(in: image, timeout: timeout)
        } catch {
            throw RedactionError.unreadable
        }
        return try compose(image, regions: regions, scale: scale)
    }

    /// Render ulang gambar asli sesuai kotak yang sedang disensor. Dipakai juga saat toggle.
    static func compose(_ original: CGImage, regions: [DetectedRegion], scale: CGFloat) throws -> RedactionResult {
        try autoreleasepool {
            let rects = regions.filter(\.isRedacted).map(\.rect)
            var final = original
            if !rects.isEmpty {
                // Render gagal tidak boleh jatuh ke gambar asli: itu membocorkan data.
                guard let rendered = BlurRenderer.render(original, redacting: rects) else {
                    throw RedactionError.renderFailed
                }
                final = rendered
            }
            guard let payload = PasteboardWriter.encode(final, scale: scale) else {
                throw RedactionError.encodingFailed
            }
            // "Tidak ada data sensitif" hanya bila memang tidak ada temuan, bukan karena dibuka pengguna.
            let outcome: RedactionOutcome = rects.isEmpty && regions.allSatisfy({ $0.category == nil })
                ? .nothingSensitive
                : .redacted(count: rects.count)
            return RedactionResult(original: original, regions: regions, scale: scale,
                                   outcome: outcome, image: final, payload: payload)
        }
    }
}
