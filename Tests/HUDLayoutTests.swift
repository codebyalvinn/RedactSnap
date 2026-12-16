import XCTest
@testable import RedactSnap

final class HUDLayoutTests: XCTestCase {
    func testLandscapeFillsWidth() {
        let size = HUDLayout.previewSize(pixels: CGSize(width: 1600, height: 600), availableHeight: 800)
        XCTAssertEqual(size.width, 420, accuracy: 0.01)
        XCTAssertEqual(HUDLayout.contentWidth(previewWidth: size.width), size.width)
    }

    func testPortraitWindowHugsImage() {
        let size = HUDLayout.previewSize(pixels: CGSize(width: 600, height: 1000), availableHeight: 800)
        XCTAssertEqual(size.height, 440, accuracy: 0.01)
        XCTAssertEqual(HUDLayout.contentWidth(previewWidth: size.width), size.width, "tanpa ruang kosong samping")
    }

    func testShortScreenLimitsHeightAndNarrowKeepsMinimum() {
        let size = HUDLayout.previewSize(pixels: CGSize(width: 100, height: 2000), availableHeight: 300)
        XCTAssertEqual(size.height, 300, accuracy: 0.01)
        XCTAssertEqual(HUDLayout.contentWidth(previewWidth: size.width), HUDLayout.minContentWidth)
    }

    func testPreviewFrameSitsBelowHeaderAndCentered() {
        let panel = CGRect(x: 100, y: 50, width: 212, height: 400)
        let frame = HUDLayout.previewFrame(in: panel, preview: CGSize(width: 180, height: 300))
        XCTAssertEqual(frame.midX, panel.midX)
        XCTAssertEqual(frame.maxY, 450 - 6 - 30 - 4)
    }

    func testGenieStartsAsWindowAndEndsAtTarget() {
        let source = CGRect(x: 500, y: 0, width: 400, height: 300)
        for target in [CGPoint(x: 0, y: 100), CGPoint(x: 700, y: 900)] {
            var union = CGRect.null
            for index in 0..<10 {
                union = union.union(GenieGeometry.slice(index, of: 10, source: source, target: target, progress: 0))
                let end = GenieGeometry.slice(index, of: 10, source: source, target: target, progress: 1)
                XCTAssertEqual(end.midX, target.x, accuracy: 0.01)
                XCTAssertEqual(end.midY, target.y, accuracy: 0.01)
            }
            XCTAssertEqual(union.minX, source.minX, accuracy: 0.01)
            XCTAssertEqual(union.maxX, source.maxX, accuracy: 0.01)
            XCTAssertEqual(union.maxY, source.maxY, accuracy: 0.01)
        }
    }

    func testGenieNearSliceLeadsTheFarOne() {
        let source = CGRect(x: 500, y: 0, width: 400, height: 300)
        let target = CGPoint(x: 0, y: 150)
        let near = GenieGeometry.slice(0, of: 10, source: source, target: target, progress: 0.4)
        let far = GenieGeometry.slice(9, of: 10, source: source, target: target, progress: 0.4)
        XCTAssertLessThan(near.height, far.height)
    }

    func testGenieSlicesNeverLeaveGaps() {
        let source = CGRect(x: 500, y: 0, width: 400, height: 300)
        for progress in stride(from: CGFloat(0), through: 1, by: 0.1) {
            for index in 0..<19 {
                let a = GenieGeometry.slice(index, of: 20, source: source, target: CGPoint(x: 0, y: 150), progress: progress)
                let b = GenieGeometry.slice(index + 1, of: 20, source: source, target: CGPoint(x: 0, y: 150), progress: progress)
                XCTAssertEqual(a.maxX, b.minX, accuracy: 0.05, "kiri, \(progress)")
                let c = GenieGeometry.slice(index, of: 20, source: source, target: CGPoint(x: 700, y: 900), progress: progress)
                let d = GenieGeometry.slice(index + 1, of: 20, source: source, target: CGPoint(x: 700, y: 900), progress: progress)
                XCTAssertEqual(c.maxY, d.minY, accuracy: 0.05, "atas, \(progress)")
            }
        }
    }
}

final class HUDCompactLayoutTests: XCTestCase {
    func testCompactIsSmallerThanExpandedAndKeepsAspect() {
        let pixels = CGSize(width: 2880, height: 1800)
        let compact = HUDLayout.previewSize(pixels: pixels, availableHeight: 800, expanded: false)
        let full = HUDLayout.previewSize(pixels: pixels, availableHeight: 800, expanded: true)
        XCTAssertLessThanOrEqual(compact.width, HUDLayout.compactMaxWidth + 0.001)
        XCTAssertLessThanOrEqual(compact.height, HUDLayout.compactLandscapeMaxHeight + 0.001)
        XCTAssertLessThan(compact.width, full.width)
        XCTAssertEqual(compact.width / compact.height, pixels.width / pixels.height, accuracy: 0.001)
    }

    func testCompactPortraitIsCappedAndDefaultIsStillFullSize() {
        let tall = HUDLayout.previewSize(pixels: CGSize(width: 600, height: 1800), availableHeight: 800, expanded: false)
        XCTAssertLessThanOrEqual(tall.height, HUDLayout.compactPortraitMaxHeight + 0.001)
        XCTAssertEqual(HUDLayout.previewSize(pixels: CGSize(width: 1600, height: 600), availableHeight: 800),
                       HUDLayout.previewSize(pixels: CGSize(width: 1600, height: 600), availableHeight: 800, expanded: true))
    }
}

final class HUDEnlargedLayoutTests: XCTestCase {
    func testHoverSizeIsLargerThanOldExpandedButCappedByAvailableHeight() {
        let pixels = CGSize(width: 2880, height: 1800)
        let old = HUDLayout.previewSize(pixels: pixels, availableHeight: 900, expanded: true)
        let hover = HUDLayout.previewSize(pixels: pixels, availableHeight: 900, expanded: true, enlarged: true)
        XCTAssertGreaterThan(hover.width, old.width)
        XCTAssertLessThanOrEqual(hover.width, HUDLayout.hoverMaxWidth + 0.001)
        let short = HUDLayout.previewSize(pixels: pixels, availableHeight: 200, expanded: true, enlarged: true)
        XCTAssertLessThanOrEqual(short.height, 200.001)
    }
}
