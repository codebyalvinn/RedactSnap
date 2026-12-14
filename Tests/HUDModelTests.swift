import XCTest
@testable import RedactSnap

@MainActor
final class HUDModelTests: XCTestCase {
    private var written: [PasteboardWriter.Payload] = []

    private func makeModel() throws -> (HUDModel, RedactionResult) {
        let context = try XCTUnwrap(CGContext(
            data: nil, width: 200, height: 100, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        for x in stride(from: 0, to: 200, by: 4) {
            context.setFillColor(CGColor(gray: x % 8 == 0 ? 0 : 1, alpha: 1))
            context.fill(CGRect(x: x, y: 0, width: 4, height: 100))
        }
        let regions = [
            DetectedRegion(rect: CGRect(x: 0, y: 60, width: 200, height: 20), category: nil, isRedacted: false),
            DetectedRegion(rect: CGRect(x: 40, y: 20, width: 60, height: 20), category: .email, isRedacted: true)
        ]
        let result = try RedactionPipeline.compose(XCTUnwrap(context.makeImage()), regions: regions, scale: 2)
        return (HUDModel(result: result, write: { self.written.append($0); return true }), result)
    }

    /// Warna di satu titik (koordinat piksel, origin kiri-atas) pada PNG yang ditulis ke clipboard.
    private func clipboardGray(_ x: Int, _ y: Int) throws -> CGFloat {
        let bitmap = try XCTUnwrap(NSBitmapImageRep(data: XCTUnwrap(written.last).png))
        return try XCTUnwrap(bitmap.colorAt(x: x, y: y)).redComponent
    }

    func testUnblurThenBlurAgainKeepsClipboardInSyncWithPreview() async throws {
        let (model, first) = try makeModel()

        model.toggle(1)
        await model.renderTask?.value
        XCTAssertEqual(try clipboardGray(69, 30), 1, accuracy: 0.05, "garis putih asli kembali")
        XCTAssertEqual(model.status, .done(.redacted(count: 0)))

        model.toggle(1)
        await model.renderTask?.value
        XCTAssertEqual(written.count, 2)
        XCTAssertEqual(written.last?.png, first.payload.png)
        XCTAssertEqual(model.status, .done(.redacted(count: 1)))
        XCTAssertEqual(model.copyCount, 2)
        let preview = try XCTUnwrap(model.image)
        XCTAssertEqual(PasteboardWriter.encode(preview, scale: 2)?.png, written.last?.png)
    }

    func testClickingAPlainLineBlursIt() async throws {
        let (model, _) = try makeModel()
        model.toggle(0)
        await model.renderTask?.value
        let gray = try clipboardGray(100, 70)
        XCTAssertTrue(gray > 0.3 && gray < 0.9, "garis hitam-putih harus melebur, nilai \(gray)")
        XCTAssertEqual(model.status, .done(.redacted(count: 2)))
    }

    func testRapidClicksOnlyWriteTheFinalState() async throws {
        let (model, _) = try makeModel()
        model.toggle(1)
        model.toggle(0)
        await model.renderTask?.value
        XCTAssertEqual(written.count, 1)
        XCTAssertEqual(model.regions.map(\.isRedacted), [true, false])
    }

    func testSupersededModelNeverOverwritesClipboard() async throws {
        let (model, _) = try makeModel()
        model.toggle(1)
        model.supersede()
        await model.renderTask?.value
        XCTAssertTrue(written.isEmpty)
    }
}
