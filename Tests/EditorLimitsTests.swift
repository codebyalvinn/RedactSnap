import XCTest
@testable import RedactSnap

final class EditorLimitsTests: XCTestCase {
    func testAcceptsFullSixKScreen() {
        XCTAssertTrue(EditorLimits.canEdit(pixelWidth: 6016, pixelHeight: 3384)) // 20,4 MP
        XCTAssertTrue(EditorLimits.canEdit(pixelWidth: 5120, pixelHeight: 2880))
    }

    func testRejectsAbove24MegapixelsOrSide8192() {
        XCTAssertFalse(EditorLimits.canEdit(pixelWidth: 6000, pixelHeight: 4001)) // 24,006 MP
        XCTAssertTrue(EditorLimits.canEdit(pixelWidth: 6000, pixelHeight: 4000))  // tepat 24 MP
        XCTAssertFalse(EditorLimits.canEdit(pixelWidth: 8193, pixelHeight: 100))
        XCTAssertTrue(EditorLimits.canEdit(pixelWidth: 8192, pixelHeight: 100))
    }

    func testRejectsEmpty() {
        XCTAssertFalse(EditorLimits.canEdit(pixelWidth: 0, pixelHeight: 10))
    }
}
