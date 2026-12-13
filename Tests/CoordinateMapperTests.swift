import XCTest
@testable import RedactSnap

final class CoordinateMapperTests: XCTestCase {
    func testBottomLeftNormalizedBoxBecomesTopLeftPixels() {
        let rect = CoordinateMapper.pixelRect(
            for: CGRect(x: 0.1, y: 0.2, width: 0.3, height: 0.1), imageWidth: 1000, imageHeight: 500
        )
        XCTAssertEqual(rect.minX, 100, accuracy: 0.001)
        XCTAssertEqual(rect.minY, 350, accuracy: 0.001)
        XCTAssertEqual(rect.width, 300, accuracy: 0.001)
        XCTAssertEqual(rect.height, 50, accuracy: 0.001)
    }

    func testFullImageBoxCoversImage() {
        let rect = CoordinateMapper.pixelRect(
            for: CGRect(x: 0, y: 0, width: 1, height: 1), imageWidth: 640, imageHeight: 480
        )
        XCTAssertEqual(rect, CGRect(x: 0, y: 0, width: 640, height: 480))
    }
}
