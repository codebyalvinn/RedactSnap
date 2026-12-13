import XCTest
@testable import RedactSnap

final class CaptureGeometryTests: XCTestCase {
    private func convert(_ rect: CGRect, screen: CGRect, scale: CGFloat) -> CGRect {
        CaptureGeometry.sourceRect(for: rect, screenFrame: screen, scale: scale)
    }

    func testRetinaAreaProducesDoublePixels() {
        let screen = CGRect(x: 0, y: 0, width: 1440, height: 900)
        let source = convert(CGRect(x: 300, y: 400, width: 400, height: 300), screen: screen, scale: 2)
        XCTAssertEqual(source, CGRect(x: 300, y: 200, width: 400, height: 300))
        let pixels = CaptureGeometry.pixelSize(of: source, scale: 2)
        XCTAssertEqual(pixels.width, 800)
        XCTAssertEqual(pixels.height, 600)
    }

    func testNonRetinaAreaKeepsPointSize() {
        let screen = CGRect(x: 0, y: 0, width: 1920, height: 1080)
        let source = convert(CGRect(x: 0, y: 0, width: 400, height: 300), screen: screen, scale: 1)
        XCTAssertEqual(source, CGRect(x: 0, y: 780, width: 400, height: 300))
        let pixels = CaptureGeometry.pixelSize(of: source, scale: 1)
        XCTAssertEqual(pixels.width, 400)
        XCTAssertEqual(pixels.height, 300)
    }

    func testMonitorLeftOfAndBelowPrimaryHasNegativeOrigin() {
        let screen = CGRect(x: -1920, y: -200, width: 1920, height: 1080)
        // Pojok kiri atas monitor kedua.
        let topLeft = convert(CGRect(x: -1920, y: 780, width: 100, height: 100), screen: screen, scale: 1)
        XCTAssertEqual(topLeft, CGRect(x: 0, y: 0, width: 100, height: 100))
        // Pojok kanan bawah.
        let bottomRight = convert(CGRect(x: -100, y: -200, width: 100, height: 50), screen: screen, scale: 1)
        XCTAssertEqual(bottomRight, CGRect(x: 1820, y: 1030, width: 100, height: 50))
    }

    func testMonitorAbovePrimary() {
        let screen = CGRect(x: 200, y: 900, width: 2560, height: 1440)
        let source = convert(CGRect(x: 210, y: 2300, width: 20, height: 30), screen: screen, scale: 2)
        XCTAssertEqual(source, CGRect(x: 10, y: 10, width: 20, height: 30))
    }

    func testFractionalSelectionSnapsOutwardToPixelGrid() {
        let screen = CGRect(x: 0, y: 0, width: 1440, height: 900)
        let source = convert(CGRect(x: 441.046875, y: 362.6328125, width: 225.578125, height: 426.1171875), screen: screen, scale: 2)
        for value in [source.minX, source.minY, source.width, source.height] {
            XCTAssertEqual(value * 2, (value * 2).rounded())
        }
        XCTAssertLessThanOrEqual(source.minX, 441.046875)
        XCTAssertGreaterThanOrEqual(source.maxX, 441.046875 + 225.578125)
    }

    func testResultNeverExceedsDisplay() {
        let screen = CGRect(x: 0, y: 0, width: 1440, height: 900)
        let source = convert(CGRect(x: 1400, y: -10, width: 100, height: 100), screen: screen, scale: 2)
        XCTAssertEqual(source.maxX, 1440)
        XCTAssertEqual(source.maxY, 900)
    }
}
