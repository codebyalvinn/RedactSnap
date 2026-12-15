import CoreGraphics
import XCTest
@testable import RedactSnap

final class EditorRendererTests: XCTestCase {
    /// Gambar dengan pola garis vertikal hitam-putih, supaya blur terdeteksi perbedaannya.
    private func stripes(width: Int = 200, height: Int = 100) -> CGImage {
        let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue)!
        for x in stride(from: 0, to: width, by: 4) {
            context.setFillColor(CGColor(gray: (x / 4) % 2 == 0 ? 0 : 1, alpha: 1))
            context.fill(CGRect(x: x, y: 0, width: 4, height: height))
        }
        return context.makeImage()!
    }

    private func pixel(_ image: CGImage, _ x: Int, _ y: Int) -> [UInt8] {
        let context = CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.draw(image, in: CGRect(x: -x, y: -(image.height - 1 - y), width: image.width, height: image.height))
        let data = context.data!.assumingMemoryBound(to: UInt8.self)
        return [data[0], data[1], data[2]]
    }

    private func state(_ image: CGImage, redacted: Bool = true) -> EditorState {
        let size = CGSize(width: image.width, height: image.height)
        let region = DetectedRegion(rect: CGRect(x: 40, y: 20, width: 80, height: 40), category: .email, isRedacted: redacted)
        return EditorState(imageSize: size, autoRegions: [AutoRegionState(id: 0, region: region)])
    }

    func testBlurChangesPixelsInsideAndKeepsOutside() throws {
        let source = stripes()
        let out = try XCTUnwrap(EditorRenderer.render(source, state: state(source), applyCrop: false))
        XCTAssertNotEqual(pixel(out, 80, 40), pixel(source, 80, 40), "dalam kotak harus berubah")
        XCTAssertEqual(pixel(out, 10, 10), pixel(source, 10, 10), "di luar kotak harus sama")
        XCTAssertEqual(pixel(out, 180, 90), pixel(source, 180, 90))
    }

    func testUnredactedRegionLeavesImageUntouched() throws {
        let source = stripes()
        let out = try XCTUnwrap(EditorRenderer.render(source, state: state(source, redacted: false), applyCrop: false))
        XCTAssertEqual(pixel(out, 80, 40), pixel(source, 80, 40))
    }

    func testCropSizeMatchesCropRect() throws {
        let source = stripes()
        var s = state(source)
        s.cropRect = CGRect(x: 30, y: 10, width: 100, height: 60)
        let out = try XCTUnwrap(EditorRenderer.render(source, state: s, applyCrop: true))
        XCTAssertEqual(out.width, 100); XCTAssertEqual(out.height, 60)
    }

    func testBlurIsAppliedBeforeCropSoRegionStaysBlurredInsideCrop() throws {
        let source = stripes()
        var s = state(source)
        s.cropRect = CGRect(x: 30, y: 10, width: 100, height: 60)
        let out = try XCTUnwrap(EditorRenderer.render(source, state: s, applyCrop: true))
        // Titik (80,40) pada sumber = (50,30) pada hasil crop.
        XCTAssertNotEqual(pixel(out, 50, 30), pixel(source, 80, 40))
    }

    func testRegionOutsideCropIsNotRenderedAndNotCounted() {
        let source = stripes()
        var s = state(source)
        s.cropRect = CGRect(x: 150, y: 0, width: 50, height: 100)
        XCTAssertEqual(s.activeRedactionCount, 0)
        XCTAssertTrue(s.activeRegions().isEmpty)
    }

    func testPreviewRenderUsesScaledRects() throws {
        let source = stripes(width: 400, height: 200)
        let base = try XCTUnwrap(EditorRenderer.previewBase(of: source, maxSide: 200))
        XCTAssertEqual(base.factor, 0.5, accuracy: 0.001)
        XCTAssertEqual(base.image.width, 200)
        var s = EditorState(imageSize: CGSize(width: 400, height: 200),
                            autoRegions: [AutoRegionState(id: 0, region: DetectedRegion(
                                rect: CGRect(x: 80, y: 40, width: 160, height: 80), category: nil, isRedacted: true))])
        s.cropRect = CGRect(x: 0, y: 0, width: 400, height: 200)
        let out = try XCTUnwrap(EditorRenderer.render(base.image, state: s, rectScale: base.factor, applyCrop: false))
        XCTAssertEqual(out.width, 200)
    }

    func testPreviewBaseIsIdentityWhenSmallEnough() throws {
        let source = stripes()
        let base = try XCTUnwrap(EditorRenderer.previewBase(of: source, maxSide: 2400))
        XCTAssertEqual(base.factor, 1)
        XCTAssertTrue(base.image === source)
    }
}
