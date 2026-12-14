import CoreText
import Foundation
import os

/// Memuat model OCR saat launch. Pemakaian pertama bisa belasan detik; tanpa ini redaksi
/// pertama akan melewati timeout dan menyalin gambar tanpa sensor.
@MainActor
final class OCRWarmUp {
    private(set) var isFinished = false
    private var task: Task<Void, Never>?

    func start() {
        guard task == nil else { return }
        task = Task { [weak self] in
            await Self.recognizeSample()
            self?.isFinished = true
        }
    }

    func wait() async {
        start()
        await task?.value
    }

    private nonisolated static func recognizeSample() async {
        let logger = Logger(subsystem: "com.redactsnap.app", category: "ocr")
        guard let image = sampleImage() else { return }
        let started = Date()
        do {
            _ = try await TextRecognizer.recognize(in: image, timeout: 90)
            let seconds = Date().timeIntervalSince(started)
            logger.notice("warm-up finished in \(seconds, privacy: .public) s")
        } catch {
            logger.error("warm-up failed")
        }
    }

    /// Harus berisi teks: gambar kosong tidak memuat model pengenalan.
    nonisolated static func sampleImage() -> CGImage? {
        guard let context = CGContext(
            data: nil, width: 480, height: 80, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        context.setFillColor(CGColor(gray: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: 480, height: 80))
        let attributes: [NSAttributedString.Key: Any] = [
            NSAttributedString.Key(kCTFontAttributeName as String): CTFontCreateWithName("Helvetica" as CFString, 28, nil)
        ]
        let line = CTLineCreateWithAttributedString(
            NSAttributedString(string: "Warm up text 12345", attributes: attributes)
        )
        context.textPosition = CGPoint(x: 20, y: 28)
        CTLineDraw(line, context)
        return context.makeImage()
    }
}
