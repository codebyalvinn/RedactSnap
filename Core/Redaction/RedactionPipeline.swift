import CoreGraphics
import Foundation

/// OCR → cocokkan pola → blur → encode. Berjalan di background; tidak menyimpan apa pun.
enum RedactionPipeline {
    static func redact(_ image: CGImage, scale: CGFloat, timeout: TimeInterval = 3) async throws -> RedactionResult {
        let regions: [DetectedRegion]?
        do {
            regions = try await TextRecognizer.recognize(in: image, timeout: timeout)
        } catch {
            regions = nil
        }

        return try autoreleasepool {
            let rects = (regions ?? []).filter(\.isRedacted).map(\.rect)
            var final = image
            if !rects.isEmpty {
                // Render gagal tidak boleh jatuh ke gambar asli: itu membocorkan data.
                guard let rendered = BlurRenderer.render(image, redacting: rects) else {
                    throw RedactionError.renderFailed
                }
                final = rendered
            }
            guard let payload = PasteboardWriter.encode(final, scale: scale) else {
                throw RedactionError.encodingFailed
            }
            let outcome: RedactionOutcome
            if regions == nil {
                outcome = .unreadable
            } else {
                outcome = rects.isEmpty ? .nothingSensitive : .redacted(count: rects.count)
            }
            return RedactionResult(outcome: outcome, image: final, payload: payload)
        }
    }
}
