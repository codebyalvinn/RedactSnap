import XCTest
@testable import RedactSnap

final class ShelfCurveTests: XCTestCase {
    func testCentreCardIsFlatSharpAndOpaque() {
        let curve = ShelfCurve(cardMidX: 270, viewportWidth: 540)
        XCTAssertEqual(curve.angle, 0, accuracy: 0.001)
        XCTAssertEqual(curve.blur, 0)
        XCTAssertEqual(curve.opacity, 1)
        XCTAssertEqual(curve.scale, 1, accuracy: 0.001)
    }

    func testEdgeCardsMirrorEachOther() {
        let left = ShelfCurve(cardMidX: 70, viewportWidth: 540)
        let right = ShelfCurve(cardMidX: 470, viewportWidth: 540)
        XCTAssertEqual(left.angle, -right.angle, accuracy: 0.001)
        XCTAssertEqual(left.blur, right.blur, accuracy: 0.001)
    }

    func testDistortionGrowsMonotonicallyTowardTheEdge() {
        var previous = ShelfCurve(cardMidX: 270, viewportWidth: 540)
        for x in stride(from: CGFloat(300), through: 700, by: 40) {
            let curve = ShelfCurve(cardMidX: x, viewportWidth: 540)
            XCTAssertGreaterThanOrEqual(abs(curve.angle), abs(previous.angle))
            XCTAssertGreaterThanOrEqual(curve.blur, previous.blur)
            XCTAssertLessThanOrEqual(curve.opacity, previous.opacity)
            XCTAssertLessThanOrEqual(curve.scale, previous.scale)
            previous = curve
        }
    }

    func testFirstTwoVisibleCardsStaySharpAndInteractive() {
        // Kartu 1 dan 2 pada posisi awal (tengah 129 dan 369) harus tajam.
        for midX in [CGFloat(129), 369] {
            let curve = ShelfCurve(cardMidX: midX, viewportWidth: 540)
            XCTAssertLessThan(curve.blur, 0.1)
            XCTAssertTrue(curve.isInteractive)
        }
        XCTAssertFalse(ShelfCurve(cardMidX: 600, viewportWidth: 540).isInteractive)
    }

    func testValuesStayBounded() {
        let far = ShelfCurve(cardMidX: 5000, viewportWidth: 540)
        XCTAssertLessThanOrEqual(abs(far.angle), ShelfCurve.limitAngle)
        XCTAssertGreaterThanOrEqual(far.opacity, 0.3)
        XCTAssertLessThanOrEqual(far.blur, 1.2 * ShelfCurve.maxBlur)
    }
}
