import XCTest
@testable import RedactSnap

final class BlurRendererTests: XCTestCase {
    /// Kotak-kotak hitam putih 4 px: detail yang harus hilang setelah diblur.
    private func checkerboard(width: Int, height: Int) throws -> CGImage {
        let context = try XCTUnwrap(CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        for x in stride(from: 0, to: width, by: 4) {
            for y in stride(from: 0, to: height, by: 4) {
                context.setFillColor(CGColor(gray: (x / 4 + y / 4) % 2 == 0 ? 0 : 1, alpha: 1))
                context.fill(CGRect(x: x, y: y, width: 4, height: 4))
            }
        }
        return try XCTUnwrap(context.makeImage())
    }

    private func pixel(_ image: CGImage, _ x: Int, _ y: Int) throws -> (red: CGFloat, alpha: CGFloat) {
        let color = try XCTUnwrap(NSBitmapImageRep(cgImage: image).colorAt(x: x, y: y))
        return (color.redComponent, color.alphaComponent)
    }

    func testRadiusGrowsWithBoxHeightButNeverBelowMinimum() {
        XCTAssertEqual(BlurRenderer.radius(for: CGRect(x: 0, y: 0, width: 100, height: 20)), 14)
        XCTAssertEqual(BlurRenderer.radius(for: CGRect(x: 0, y: 0, width: 900, height: 120)), 48)
    }

    /// Nomor kartu dengan tinggi huruf besar, lewat OCR sungguhan: setelah diblur tidak boleh
    /// tersisa kontras yang membentuk angka.
    func testCardNumberIn120PixelTextBecomesUnreadable() async throws {
        let context = try XCTUnwrap(CGContext(
            data: nil, width: 1600, height: 300, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
        NSColor.white.setFill()
        NSRect(x: 0, y: 0, width: 1600, height: 300).fill()
        ("4111 1111 1111 1111" as NSString).draw(
            at: NSPoint(x: 60, y: 60),
            withAttributes: [.font: NSFont.systemFont(ofSize: 140), .foregroundColor: NSColor.black]
        )
        NSGraphicsContext.current = nil
        let image = try XCTUnwrap(context.makeImage())

        let result = try await RedactionPipeline.redact(image, scale: 2, timeout: 60)
        XCTAssertEqual(result.outcome, .redacted(count: 1))
        let regions = try await TextRecognizer.recognize(in: image, timeout: 60)
        let card = try XCTUnwrap(regions.first { $0.category == .card })
        XCTAssertGreaterThanOrEqual(card.rect.height, 100, "teks uji harus benar-benar besar")

        // Titik tergelap di seluruh gambar hasil (termasuk tepi di luar kotak OCR).
        let bitmap = NSBitmapImageRep(cgImage: result.image)
        var darkest: CGFloat = 1
        for x in stride(from: 0, to: result.image.width, by: 3) {
            for y in stride(from: 0, to: result.image.height, by: 3) {
                darkest = min(darkest, bitmap.colorAt(x: x, y: y)?.redComponent ?? 1)
            }
        }
        XCTAssertGreaterThan(darkest, 0.85, "masih ada bentuk angka yang terlihat")
    }

    func testBlursOnlyInsidePaddedRectUsingTopLeftCoordinates() throws {
        let image = try checkerboard(width: 200, height: 120)
        // Kotak di bagian ATAS gambar.
        let output = try XCTUnwrap(BlurRenderer.render(image, redacting: [CGRect(x: 60, y: 20, width: 80, height: 30)]))

        XCTAssertEqual(output.width, 200)
        XCTAssertEqual(output.height, 120)
        for (x, y) in [(100, 35), (57, 17), (143, 53)] {
            XCTAssertEqual(try pixel(output, x, y).red, 0.73, accuracy: 0.2, "diblur di (\(x), \(y))")
        }
        for (x, y) in [(1, 1), (40, 35), (100, 90), (198, 118)] {
            XCTAssertEqual(try pixel(output, x, y).red, try pixel(image, x, y).red, accuracy: 0.02, "utuh di (\(x), \(y))")
        }
    }

    func testRectAtImageEdgeStaysOpaque() throws {
        let image = try checkerboard(width: 100, height: 60)
        let output = try XCTUnwrap(BlurRenderer.render(image, redacting: [CGRect(x: 0, y: 0, width: 100, height: 60)]))
        for (x, y) in [(0, 0), (99, 0), (0, 59), (99, 59), (50, 30)] {
            XCTAssertEqual(try pixel(output, x, y).alpha, 1, accuracy: 0.01)
        }
    }
}
