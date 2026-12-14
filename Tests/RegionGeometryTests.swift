import XCTest
@testable import RedactSnap

final class RegionGeometryTests: XCTestCase {
    func testPixelRectScalesToPreviewPoints() {
        let rect = RegionGeometry.viewRect(for: CGRect(x: 100, y: 200, width: 400, height: 40), factor: 0.25)
        XCTAssertEqual(rect, CGRect(x: 25, y: 50, width: 100, height: 10))
    }

    func testSmallBoxGetsTwelvePointHitTargetAroundSameCenter() {
        let visual = CGRect(x: 50, y: 50, width: 6, height: 4)
        let hit = RegionGeometry.hitRect(for: visual)
        XCTAssertEqual(hit.size, CGSize(width: 12, height: 12))
        XCTAssertEqual(hit.midX, visual.midX)
        XCTAssertEqual(hit.midY, visual.midY)
    }

    func testLargeBoxHitTargetIsUnchanged() {
        let visual = CGRect(x: 1, y: 2, width: 80, height: 20)
        XCTAssertEqual(RegionGeometry.hitRect(for: visual), visual)
    }

    func testSensitiveTokensSitAboveLinesAndBlurredLinesAboveTokens() {
        let token = DetectedRegion(rect: .zero, category: .email, isRedacted: true)
        let line = DetectedRegion(rect: .zero, category: nil, isRedacted: false)
        let blurredLine = DetectedRegion(rect: .zero, category: nil, isRedacted: true)
        XCTAssertEqual(RegionGeometry.drawingOrder(of: [token, line, blurredLine]), [1, 0, 2])
    }
}
