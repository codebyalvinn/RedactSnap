import XCTest
@testable import RedactSnap

final class SelectionGeometryTests: XCTestCase {
    private let bounds = CGRect(x: 0, y: 0, width: 1000, height: 600)

    func testRectIsNormalizedForAnyDragDirection() {
        let expected = CGRect(x: 100, y: 50, width: 200, height: 100)
        let topRight = CGPoint(x: 300, y: 150)
        let bottomLeft = CGPoint(x: 100, y: 50)
        XCTAssertEqual(SelectionGeometry.rect(from: bottomLeft, to: topRight, in: bounds), expected)
        XCTAssertEqual(SelectionGeometry.rect(from: topRight, to: bottomLeft, in: bounds), expected)
    }

    func testDragOutsideScreenIsClampedToStartingScreen() {
        let rect = SelectionGeometry.rect(from: CGPoint(x: 900, y: 500), to: CGPoint(x: 1500, y: -40), in: bounds)
        XCTAssertEqual(rect, CGRect(x: 900, y: 0, width: 100, height: 500))
    }

    func testSelectionSmallerThanEightPointsIsRejected() {
        XCTAssertFalse(SelectionGeometry.isLargeEnough(CGRect(x: 0, y: 0, width: 7.9, height: 200)))
        XCTAssertFalse(SelectionGeometry.isLargeEnough(CGRect(x: 0, y: 0, width: 200, height: 7.9)))
        XCTAssertTrue(SelectionGeometry.isLargeEnough(CGRect(x: 0, y: 0, width: 8, height: 8)))
    }

    func testGlobalRectHandlesNegativeScreenOrigin() {
        let screen = CGRect(x: -1920, y: -200, width: 1920, height: 1080)
        let global = SelectionGeometry.globalRect(CGRect(x: 10, y: 20, width: 30, height: 40), screenFrame: screen)
        XCTAssertEqual(global, CGRect(x: -1910, y: -180, width: 30, height: 40))
    }

    func testLabelSitsBelowBottomRightCorner() {
        let origin = SelectionGeometry.labelOrigin(
            size: CGSize(width: 60, height: 20),
            selection: CGRect(x: 100, y: 100, width: 200, height: 100),
            bounds: bounds
        )
        XCTAssertEqual(origin, CGPoint(x: 240, y: 76))
    }

    func testLabelStaysOnScreenNearEdges() {
        let origin = SelectionGeometry.labelOrigin(
            size: CGSize(width: 60, height: 20),
            selection: CGRect(x: 0, y: 0, width: 10, height: 100),
            bounds: bounds
        )
        XCTAssertEqual(origin, CGPoint(x: 0, y: 4))
    }
}
