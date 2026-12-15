import CoreGraphics
import Foundation
@preconcurrency import Vision

/// OCR on-device. Untuk redaksi, teks hasil OCR tidak keluar dari tipe ini (hanya kotak dan kategori).
/// `recognizeWords` khusus fitur salin teks di editor: kata tetap di memori editor, tidak pernah di-log.
enum TextRecognizer {
    static func recognize(in image: CGImage, timeout: TimeInterval = 3) async throws -> [DetectedRegion] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        // Wajib false: kamus bahasa akan mengubah API key, token, dan email.
        request.usesLanguageCorrection = false
        request.recognitionLanguages = ["en-US"]

        return try await withCheckedThrowingContinuation { continuation in
            let once = SingleResume(continuation)
            DispatchQueue.global(qos: .userInitiated).async {
                autoreleasepool {
                    do {
                        try VNImageRequestHandler(cgImage: image).perform([request])
                        let found = regions(from: request.results ?? [], width: image.width, height: image.height)
                        once.resume(with: .success(found))
                    } catch {
                        once.resume(with: .failure(error))
                    }
                }
            }
            // `weak` agar timer tidak menahan hasil OCR setelah selesai.
            DispatchQueue.global().asyncAfter(deadline: .now() + timeout) { [weak request] in
                if once.resume(with: .failure(TextRecognizerError.timedOut)) {
                    request?.cancel()
                }
            }
        }
    }

    /// Kata per kata dengan kotaknya, untuk salin teks. Konfigurasi Vision sama dengan `recognize`.
    static func recognizeWords(in image: CGImage, timeout: TimeInterval = 3) async throws -> [OCRWord] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        request.recognitionLanguages = ["en-US"]

        return try await withCheckedThrowingContinuation { continuation in
            let once = SingleResume(continuation)
            DispatchQueue.global(qos: .userInitiated).async {
                autoreleasepool {
                    do {
                        try VNImageRequestHandler(cgImage: image).perform([request])
                        once.resume(with: .success(words(from: request.results ?? [], width: image.width, height: image.height)))
                    } catch {
                        once.resume(with: .failure(error))
                    }
                }
            }
            DispatchQueue.global().asyncAfter(deadline: .now() + timeout) { [weak request] in
                if once.resume(with: .failure(TextRecognizerError.timedOut)) { request?.cancel() }
            }
        }
    }

    private static func words(from observations: [VNRecognizedTextObservation], width: Int, height: Int) -> [OCRWord] {
        var result: [OCRWord] = []
        for (line, observation) in observations.enumerated() {
            guard let candidate = observation.topCandidates(1).first else { continue }
            let text = candidate.string
            var index = text.startIndex
            while index < text.endIndex {
                // Lewati spasi, lalu ambil satu kata utuh.
                while index < text.endIndex, text[index].isWhitespace { index = text.index(after: index) }
                guard index < text.endIndex else { break }
                var end = index
                while end < text.endIndex, !text[end].isWhitespace { end = text.index(after: end) }
                let range = index..<end
                if let box = try? candidate.boundingBox(for: range)?.boundingBox {
                    result.append(OCRWord(text: String(text[range]),
                                          rect: CoordinateMapper.pixelRect(for: box, imageWidth: width, imageHeight: height),
                                          line: line))
                }
                index = end
            }
        }
        return result
    }

    /// Temuan sensitif (kotak per token), ditambah kotak baris biasa yang bisa diklik.
    private static func regions(
        from observations: [VNRecognizedTextObservation],
        width: Int,
        height: Int
    ) -> [DetectedRegion] {
        var regions: [DetectedRegion] = []
        for observation in observations {
            guard let candidate = observation.topCandidates(1).first else { continue }
            let text = candidate.string
            let matches = SensitivePatterns.matches(in: text)

            // Baris yang seluruhnya sensitif tidak perlu kotak baris kedua.
            if !(matches.count == 1 && matches[0].range == text.startIndex..<text.endIndex) {
                let rect = CoordinateMapper.pixelRect(for: observation.boundingBox, imageWidth: width, imageHeight: height)
                regions.append(DetectedRegion(rect: rect, category: nil, isRedacted: false))
            }
            for match in matches {
                // Bila kotak token tidak tersedia, sensor seluruh baris (lebih aman daripada bocor).
                let box = (try? candidate.boundingBox(for: match.range))?.boundingBox ?? observation.boundingBox
                let rect = CoordinateMapper.pixelRect(for: box, imageWidth: width, imageHeight: height)
                regions.append(DetectedRegion(rect: rect, category: match.category, isRedacted: true))
            }
        }
        return regions
    }
}
