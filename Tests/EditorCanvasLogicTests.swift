import XCTest
@testable import RedactSnap

/// Logika kanvas yang diekstrak dari view (H6S1).
final class EditorCanvasLogicTests: XCTestCase {
    func testRectFromAnyDragDirection() {
        let expected = CGRect(x: 10, y: 20, width: 30, height: 40)
        XCTAssertEqual(EditorGeometry.rect(from: CGPoint(x: 10, y: 20), to: CGPoint(x: 40, y: 60)), expected)
        XCTAssertEqual(EditorGeometry.rect(from: CGPoint(x: 40, y: 20), to: CGPoint(x: 10, y: 60)), expected)
        XCTAssertEqual(EditorGeometry.rect(from: CGPoint(x: 5, y: 5), to: CGPoint(x: 5, y: 5)).size, .zero)
    }

    func testHitRectGrowsOnlySmallSides() {
        XCTAssertEqual(EditorGeometry.hitRect(CGRect(x: 0, y: 0, width: 100, height: 4)), CGRect(x: 0, y: -4, width: 100, height: 12))
        let big = CGRect(x: 3, y: 4, width: 50, height: 20)
        XCTAssertEqual(EditorGeometry.hitRect(big), big)
    }

    func testSmallestHitPrefersTokenOverItsLine() {
        let line = CGRect(x: 0, y: 0, width: 300, height: 20), token = CGRect(x: 100, y: 0, width: 60, height: 20)
        XCTAssertEqual(EditorGeometry.smallestHit(at: CGPoint(x: 120, y: 10), in: [line, token]), 1)
        XCTAssertEqual(EditorGeometry.smallestHit(at: CGPoint(x: 20, y: 10), in: [line, token]), 0)
        XCTAssertNil(EditorGeometry.smallestHit(at: CGPoint(x: 20, y: 200), in: [line, token]))
        XCTAssertNil(EditorGeometry.smallestHit(at: .zero, in: []))
    }

    func testLoupeFlipsNearRightAndBottomEdges() {
        let bounds = CGRect(x: 0, y: 0, width: 800, height: 600)
        XCTAssertEqual(EditorGeometry.loupeOrigin(cursor: CGPoint(x: 100, y: 100), side: 117, label: 24, in: bounds),
                       CGPoint(x: 122, y: 122))
        XCTAssertEqual(EditorGeometry.loupeOrigin(cursor: CGPoint(x: 790, y: 590), side: 117, label: 24, in: bounds),
                       CGPoint(x: 790 - 22 - 117, y: 590 - 22 - 117 - 24))
    }

    func testTinyShapesAreIgnored() {
        XCTAssertFalse(AnnotationKind.arrow(from: .zero, to: CGPoint(x: 2, y: 2)).isLargeEnough)
        XCTAssertTrue(AnnotationKind.arrow(from: .zero, to: CGPoint(x: 0, y: 4)).isLargeEnough)
        XCTAssertFalse(AnnotationKind.rectangle(CGRect(x: 0, y: 0, width: 100, height: 3)).isLargeEnough)
        XCTAssertTrue(AnnotationKind.highlight(CGRect(x: 0, y: 0, width: 4, height: 4)).isLargeEnough)
        XCTAssertTrue(AnnotationKind.pen(points: [.zero], width: 4).isLargeEnough, "satu titik pena tetap sah")
    }

    func testZoomPercentAndLimits() {
        // Retina: gambar 2000 px tampil pas di 500 pt → 50% ukuran asli.
        XCTAssertEqual(EditorZoom.percent(zoom: 1, fit: 0.25, scale: 2), 50)
        XCTAssertEqual(EditorZoom.actualSizeZoom(fit: 0.25, scale: 2), 2, accuracy: 0.0001)
        XCTAssertEqual(EditorZoom.percent(zoom: EditorZoom.maxZoom(fit: 0.25, scale: 2), fit: 0.25, scale: 2), 800)
        XCTAssertEqual(EditorZoom.clamped(0.2, fit: 0.25, scale: 2), 1)
        XCTAssertEqual(EditorZoom.clamped(999, fit: 0.25, scale: 2), 16, accuracy: 0.0001)
        XCTAssertTrue(EditorZoom.maxZoom(fit: 0, scale: 2).isFinite)
    }
}
