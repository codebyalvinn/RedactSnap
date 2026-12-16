import XCTest
@testable import RedactSnap

/// Letak Quick-HUD dan penanda potret shelf (diekstrak di H6S1).
final class PanelLayoutTests: XCTestCase {
    func testHUDStaysPinnedToBottomRightWhenGrowing() {
        let area = CGRect(x: 0, y: 0, width: 1440, height: 875), anchor = CGPoint(x: 1420, y: 20)
        let small = HUDLayout.anchoredFrame(size: CGSize(width: 232, height: 186), anchor: anchor, area: area)
        let large = HUDLayout.anchoredFrame(size: CGSize(width: 692, height: 500), anchor: anchor, area: area)
        XCTAssertEqual(small.maxX, 1420); XCTAssertEqual(large.maxX, 1420)
        XCTAssertEqual(small.minY, 20); XCTAssertEqual(large.minY, 20)
    }

    func testHUDIsPushedBackInsideTheScreen() {
        // Layar kedua di kiri (origin negatif).
        let area = CGRect(x: -1280, y: 100, width: 1280, height: 700)
        let frame = HUDLayout.anchoredFrame(size: CGSize(width: 680, height: 500), anchor: CGPoint(x: -700, y: 700), area: area)
        XCTAssertTrue(area.contains(frame))
        XCTAssertEqual(HUDLayout.anchoredFrame(size: CGSize(width: 10, height: 10), anchor: .zero, area: nil),
                       CGRect(x: -10, y: 0, width: 10, height: 10))
    }

    func testShelfSnapshotExpiresWhenAnythingVisibleChanges() {
        let ids = [UUID(), UUID()], size = CGSize(width: 540, height: 220)
        let start = Date(timeIntervalSince1970: 600)
        func make(_ ids: [UUID], after seconds: TimeInterval = 0, look: String = "Aqua", size: CGSize = size) -> String {
            ShelfSnapshotSignature.make(ids: ids, date: start.addingTimeInterval(seconds), appearance: look, size: size)
        }
        let base = make(ids)
        XCTAssertEqual(base, make(ids, after: 59))
        XCTAssertNotEqual(base, make(ids, after: 60))
        XCTAssertNotEqual(base, make(ids.reversed()))
        XCTAssertNotEqual(base, make(ids, look: "DarkAqua"))
        XCTAssertNotEqual(base, make(ids, size: CGSize(width: 540, height: 221)))
    }
}
