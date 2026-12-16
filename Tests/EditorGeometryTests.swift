import XCTest
@testable import RedactSnap

final class EditorGeometryTests: XCTestCase {
    private let bounds = CGRect(x: 0, y: 0, width: 1000, height: 500)

    func testDisplayRectIsAspectFitAndCentered() {
        let canvas = CGRect(x: 0, y: 0, width: 548, height: 348)
        let display = EditorGeometry.displayRect(visible: CGRect(x: 0, y: 0, width: 1000, height: 500), in: canvas, inset: 24)
        XCTAssertEqual(display.width, 500, accuracy: 0.001)
        XCTAssertEqual(display.height, 250, accuracy: 0.001)
        XCTAssertEqual(display.midX, canvas.midX, accuracy: 0.001)
        XCTAssertEqual(display.midY, canvas.midY, accuracy: 0.001)
    }

    func testCanvasImageRoundTripWithCropAndOffsetOrigin() {
        let visible = CGRect(x: 200, y: 100, width: 400, height: 200)
        let display = CGRect(x: 50, y: 30, width: 800, height: 400)   // faktor 2
        let image = CGPoint(x: 300, y: 150)
        let canvas = EditorGeometry.canvasPoint(fromImage: image, display: display, visible: visible)
        XCTAssertEqual(canvas.x, 250, accuracy: 0.001)
        XCTAssertEqual(canvas.y, 130, accuracy: 0.001)
        let back = EditorGeometry.imagePoint(fromCanvas: canvas, display: display, visible: visible)
        XCTAssertEqual(back.x, image.x, accuracy: 0.001)
        XCTAssertEqual(back.y, image.y, accuracy: 0.001)
        // Titik di pojok kiri-atas tampilan = pojok kiri-atas area crop (bukan gambar penuh).
        let corner = EditorGeometry.imagePoint(fromCanvas: display.origin, display: display, visible: visible)
        XCTAssertEqual(corner, visible.origin)
    }

    func testNormalizedContentsRect() {
        let n = EditorGeometry.normalized(CGRect(x: 250, y: 100, width: 500, height: 200), in: CGSize(width: 1000, height: 400))
        XCTAssertEqual(n, CGRect(x: 0.25, y: 0.25, width: 0.5, height: 0.5))
    }

    func testClampKeepsRectInsideBounds() {
        let r = EditorGeometry.clamp(CGRect(x: 900, y: -40, width: 300, height: 100), to: bounds)
        XCTAssertEqual(r, CGRect(x: 700, y: 0, width: 300, height: 100))
        let big = EditorGeometry.clamp(CGRect(x: 0, y: 0, width: 5000, height: 5000), to: bounds)
        XCTAssertEqual(big, bounds)
    }

    func testNewCropEnforcesMinimumAndClamps() {
        let tiny = EditorGeometry.newCrop(from: CGPoint(x: 100, y: 100), to: CGPoint(x: 102, y: 103), bounds: bounds)
        XCTAssertGreaterThanOrEqual(tiny.width, EditorLimits.minCropSide)
        XCTAssertGreaterThanOrEqual(tiny.height, EditorLimits.minCropSide)
        let outside = EditorGeometry.newCrop(from: CGPoint(x: -50, y: -50), to: CGPoint(x: 5000, y: 5000), bounds: bounds)
        XCTAssertEqual(outside, bounds)
    }

    func testResizeFreeCorner() {
        let rect = CGRect(x: 100, y: 100, width: 200, height: 100)
        let r = EditorGeometry.resize(rect, handle: .bottomRight, to: CGPoint(x: 400, y: 260), bounds: bounds)
        XCTAssertEqual(r, CGRect(x: 100, y: 100, width: 300, height: 160))
    }

    func testResizeCannotInvertOrGoBelowMinimum() {
        let rect = CGRect(x: 100, y: 100, width: 200, height: 100)
        let r = EditorGeometry.resize(rect, handle: .left, to: CGPoint(x: 900, y: 0), bounds: bounds)
        XCTAssertEqual(r.width, EditorLimits.minCropSide, accuracy: 0.001)
        XCTAssertEqual(r.maxX, 300, accuracy: 0.001)
    }

    func testResizeClampsToBounds() {
        let rect = CGRect(x: 100, y: 100, width: 200, height: 100)
        let r = EditorGeometry.resize(rect, handle: .topLeft, to: CGPoint(x: -500, y: -500), bounds: bounds)
        XCTAssertEqual(r.minX, 0); XCTAssertEqual(r.minY, 0)
        XCTAssertEqual(r.maxX, 300); XCTAssertEqual(r.maxY, 200)
    }

    func testResizeLockedAspectKeepsRatio() {
        let rect = CGRect(x: 100, y: 100, width: 200, height: 100)
        let r = EditorGeometry.resize(rect, handle: .bottomRight, to: CGPoint(x: 500, y: 130), bounds: bounds, lockAspect: true)
        XCTAssertEqual(r.width / r.height, 2, accuracy: 0.001)
        XCTAssertEqual(r.origin, rect.origin)
    }

    func testMoveStaysInsideBounds() {
        let r = EditorGeometry.move(CGRect(x: 800, y: 400, width: 150, height: 80), by: CGSize(width: 500, height: 500), within: bounds)
        XCTAssertEqual(r.maxX, 1000); XCTAssertEqual(r.maxY, 500)
    }

    func testHandleHitTest() {
        let rect = CGRect(x: 100, y: 100, width: 200, height: 100)
        XCTAssertEqual(EditorGeometry.handle(at: CGPoint(x: 101, y: 99), in: rect), .topLeft)
        XCTAssertEqual(EditorGeometry.handle(at: CGPoint(x: 200, y: 100), in: rect), .top)
        XCTAssertEqual(EditorGeometry.handle(at: CGPoint(x: 300, y: 150), in: rect), .right)
        XCTAssertEqual(EditorGeometry.handle(at: CGPoint(x: 299, y: 201), in: rect), .bottomRight)
        XCTAssertNil(EditorGeometry.handle(at: CGPoint(x: 200, y: 150), in: rect))
        XCTAssertNil(EditorGeometry.handle(at: CGPoint(x: 600, y: 600), in: rect))
    }

    func testPixelCropRoundsOutwardAndClips() {
        let r = EditorGeometry.pixelCrop(CGRect(x: 10.4, y: 10.6, width: 100.2, height: 50.1), in: CGSize(width: 100, height: 60))
        XCTAssertEqual(r.minX, 10); XCTAssertEqual(r.maxX, 100); XCTAssertEqual(r.maxY, 60)
    }

    func testWindowSizeNeverUpscalesAndRespectsLimits() {
        // 400×300 pt di layar 1440×900: ditampilkan 1:1, tapi minimal 560×380.
        let small = EditorGeometry.windowSize(imagePixels: CGSize(width: 800, height: 600), scale: 2,
                                              visibleFrame: CGSize(width: 1440, height: 900))
        XCTAssertEqual(small.width, EditorGeometry.minWindow.width); XCTAssertEqual(small.height, 600 / 2 + 48 + EditorGeometry.chromeHeight, accuracy: 0.001)
        // Layar penuh: dibatasi 1200×800.
        let large = EditorGeometry.windowSize(imagePixels: CGSize(width: 5120, height: 2880), scale: 2,
                                              visibleFrame: CGSize(width: 2560, height: 1440))
        XCTAssertLessThanOrEqual(large.width, 1200); XCTAssertLessThanOrEqual(large.height, 800)
        // Gambar mini (< 64 px): jendela tetap minimal.
        let tiny = EditorGeometry.windowSize(imagePixels: CGSize(width: 40, height: 30), scale: 1,
                                             visibleFrame: CGSize(width: 1440, height: 900))
        XCTAssertEqual(tiny, EditorGeometry.minWindow)
    }
}

final class EditorZoomGeometryTests: XCTestCase {
    private let visible = CGRect(x: 0, y: 0, width: 1000, height: 500)
    private let bounds = CGRect(x: 0, y: 0, width: 548, height: 300)   // area dalam = 500 × 252

    func testZoomOneEqualsFit() {
        XCTAssertEqual(EditorGeometry.displayRect(visible: visible, in: bounds, zoom: 1, pan: .zero),
                       EditorGeometry.displayRect(visible: visible, in: bounds))
    }

    func testZoomScalesAboutTheCenterAndPanIsClamped() {
        let fit = EditorGeometry.displayRect(visible: visible, in: bounds)
        let zoomed = EditorGeometry.displayRect(visible: visible, in: bounds, zoom: 4, pan: .zero)
        XCTAssertEqual(zoomed.width, fit.width * 4, accuracy: 0.001)
        XCTAssertEqual(zoomed.midX, fit.midX, accuracy: 0.001)
        // Geser berlebihan: tepi kiri gambar berhenti tepat di tepi kiri area (inset 24).
        let far = EditorGeometry.displayRect(visible: visible, in: bounds, zoom: 4, pan: CGSize(width: 99999, height: 0))
        XCTAssertEqual(far.minX, 24, accuracy: 0.001)
        let farLeft = EditorGeometry.displayRect(visible: visible, in: bounds, zoom: 4, pan: CGSize(width: -99999, height: 0))
        XCTAssertEqual(farLeft.maxX, bounds.maxX - 24, accuracy: 0.001)
    }

    func testImageSmallerThanTheAreaStaysCentered() {
        let rect = EditorGeometry.displayRect(visible: visible, in: bounds, zoom: 0.5, pan: CGSize(width: 80, height: 80))
        XCTAssertEqual(rect.midX, bounds.midX, accuracy: 0.001)
        XCTAssertEqual(rect.midY, bounds.midY, accuracy: 0.001)
    }

    /// Titik gambar di bawah kursor tidak bergeser saat zoom.
    func testZoomKeepsThePointUnderTheCursorFixed() {
        let anchor = CGPoint(x: 400, y: 120)
        let before = EditorGeometry.displayRect(visible: visible, in: bounds, zoom: 1, pan: .zero)
        let imagePoint = EditorGeometry.imagePoint(fromCanvas: anchor, display: before, visible: visible)
        let result = EditorGeometry.zoomed(visible: visible, bounds: bounds, zoom: 1, pan: .zero, to: 3, anchor: anchor)
        let after = EditorGeometry.displayRect(visible: visible, in: bounds, zoom: result.zoom, pan: result.pan)
        let back = EditorGeometry.canvasPoint(fromImage: imagePoint, display: after, visible: visible)
        XCTAssertEqual(back.x, anchor.x, accuracy: 0.01)
        XCTAssertEqual(back.y, anchor.y, accuracy: 0.01)
    }

    func testZoomOutReturnsToCenterPan() {
        let zoomedIn = EditorGeometry.zoomed(visible: visible, bounds: bounds, zoom: 1, pan: .zero, to: 4, anchor: CGPoint(x: 80, y: 60))
        let out = EditorGeometry.zoomed(visible: visible, bounds: bounds, zoom: zoomedIn.zoom, pan: zoomedIn.pan, to: 1, anchor: CGPoint(x: 80, y: 60))
        XCTAssertEqual(out.pan, .zero)
    }
}
