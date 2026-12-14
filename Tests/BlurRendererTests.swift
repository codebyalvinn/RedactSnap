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
