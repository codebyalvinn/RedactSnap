import XCTest
@testable import RedactSnap

@MainActor
final class DragOutTests: XCTestCase {
    private let store = DragFileStore(directory: FileManager.default.temporaryDirectory
        .appendingPathComponent("RedactSnap-drag-tests", isDirectory: true))

    override func tearDown() async throws {
        store.cleanUp()
    }

    func testWritesPNGFileAndCleansUp() throws {
        let data = Data([0x89, 0x50, 0x4E, 0x47])
        let first = try XCTUnwrap(store.write(data))
        let second = try XCTUnwrap(store.write(data))
        XCTAssertNotEqual(first, second)
        XCTAssertEqual(first.pathExtension, "png")
        XCTAssertTrue(first.lastPathComponent.hasPrefix("RedactSnap "))
        XCTAssertEqual(try Data(contentsOf: first), data)
        store.cleanUp()
        XCTAssertFalse(FileManager.default.fileExists(atPath: store.directory.path))
    }

    func testDragIsBlockedWhileToggleIsRendering() async throws {
        let context = try XCTUnwrap(CGContext(
            data: nil, width: 200, height: 100, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.setFillColor(.black)
        context.fill(CGRect(x: 20, y: 40, width: 60, height: 20))
        let image = try XCTUnwrap(context.makeImage())
        let region = DetectedRegion(rect: CGRect(x: 20, y: 40, width: 60, height: 20),
                                    category: .email, isRedacted: false)
        let result = try RedactionPipeline.compose(image, regions: [region], scale: 1)
        var written: [Data] = []
        let model = HUDModel(result: result, write: { written.append($0.png); return true })
        XCTAssertEqual(model.dragContent?.png, result.payload.png)

        model.toggle(0)
        XCTAssertNil(model.dragContent, "gambar belum disensor tidak boleh bisa diseret")
        await model.renderTask?.value
        XCTAssertEqual(model.dragContent?.png, written.last)
        XCTAssertNotEqual(model.dragContent?.png, result.payload.png)
    }

    func testHitTestingFollowsDrawingOrder() {
        let regions = [
            DetectedRegion(rect: CGRect(x: 0, y: 0, width: 200, height: 40), category: nil, isRedacted: false),
            DetectedRegion(rect: CGRect(x: 100, y: 10, width: 60, height: 20), category: .email, isRedacted: true)
        ]
        XCTAssertEqual(RegionGeometry.index(at: CGPoint(x: 60, y: 10), in: regions, factor: 0.5), 1)
        XCTAssertEqual(RegionGeometry.index(at: CGPoint(x: 10, y: 10), in: regions, factor: 0.5), 0)
        XCTAssertNil(RegionGeometry.index(at: CGPoint(x: 10, y: 60), in: regions, factor: 0.5))
    }
}
