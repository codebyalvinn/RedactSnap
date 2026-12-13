import XCTest
@testable import RedactSnap

/// OCR Vision sungguhan pada fixture berisi data palsu.
final class TextRecognizerTests: XCTestCase {
    private func image(_ name: String) throws -> CGImage {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: name, withExtension: "png"))
        let data = try Data(contentsOf: url)
        return try XCTUnwrap(NSBitmapImageRep(data: data)?.cgImage)
    }

    func testDetectsEveryCategoryInFixtureAtTokenLevel() async throws {
        let regions = try await TextRecognizer.recognize(in: image("sensitive"), timeout: 30)
        let sensitive = regions.filter { $0.category != nil }
        let lines = regions.filter { $0.category == nil }

        XCTAssertEqual(
            sensitive.map(\.category), [.email, .apiKey, .card, .ipv4],
            "urutan dari atas ke bawah"
        )
        XCTAssertEqual(lines.count, 4)
        XCTAssertTrue(sensitive.allSatisfy(\.isRedacted))
        XCTAssertFalse(lines.contains(where: \.isRedacted))

        // Kotak token: berada di dalam barisnya, lebih sempit, dan tidak menutup label di kiri.
        for (token, line) in zip(sensitive, lines) {
            XCTAssertEqual(token.rect.midY, line.rect.midY, accuracy: 15)
            XCTAssertLessThan(token.rect.width, line.rect.width * 0.85)
            XCTAssertGreaterThan(token.rect.minX, line.rect.minX + 60)
        }
        // Koordinat kiri-atas: baris pertama digambar pada y = 40.
        XCTAssertEqual(try XCTUnwrap(lines.first).rect.minY, 40, accuracy: 20)
    }

    func testFindsSmallTextInFullscreenCapture() async throws {
        let started = Date()
        let regions = try await TextRecognizer.recognize(in: image("fullscreen"), timeout: 30)
        print("OCR fullscreen: \(String(format: "%.2f", Date().timeIntervalSince(started))) dtk")
        XCTAssertEqual(regions.compactMap(\.category), [.email, .ipv4])
    }

    func testBlankImageHasNoRegions() async throws {
        let context = try XCTUnwrap(CGContext(
            data: nil, width: 200, height: 100, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        let regions = try await TextRecognizer.recognize(in: XCTUnwrap(context.makeImage()), timeout: 30)
        XCTAssertEqual(regions, [])
    }

    func testTimeoutThrows() async throws {
        let input = try image("fullscreen")
        do {
            _ = try await TextRecognizer.recognize(in: input, timeout: 0)
            XCTFail("Seharusnya timeout")
        } catch {
            XCTAssertTrue(error is TextRecognizerError)
        }
    }
}
