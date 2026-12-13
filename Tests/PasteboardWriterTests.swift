import XCTest
@testable import RedactSnap

final class PasteboardWriterTests: XCTestCase {
    func testWritesPNGAndTIFFAtFullPixelSizeWithRetinaDPI() throws {
        let context = try XCTUnwrap(CGContext(
            data: nil, width: 800, height: 600, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        let image = try XCTUnwrap(context.makeImage())
        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }

        let payload = try XCTUnwrap(PasteboardWriter.encode(image, scale: 2))
        XCTAssertTrue(PasteboardWriter.write(payload, to: pasteboard))

        for type in [NSPasteboard.PasteboardType.png, .tiff] {
            let data = try XCTUnwrap(pasteboard.data(forType: type))
            let bitmap = try XCTUnwrap(NSBitmapImageRep(data: data))
            XCTAssertEqual(bitmap.pixelsWide, 800)
            XCTAssertEqual(bitmap.pixelsHigh, 600)
            XCTAssertEqual(bitmap.size.width, 400, accuracy: 0.5)
        }
    }
}
