import CoreGraphics
import XCTest
@testable import RedactSnap

final class AnnotationShapesTests: XCTestCase {
    private func state(_ w: CGFloat = 2200, _ h: CGFloat = 1100) -> EditorState { EditorState(imageSize: CGSize(width: w, height: h)) }

    func testDefaultSizesFollowImageNotZoom() {
        XCTAssertEqual(EditorLimits.lineWidth(shortSide: 1100), 5, accuracy: 0.001)
        XCTAssertEqual(EditorLimits.lineWidth(shortSide: 200), 3)
    }

    func testArrowSnapsTo45Degrees() {
        let end = AnnotationMetrics.snapped45(from: .zero, to: CGPoint(x: 100, y: 30))
        XCTAssertEqual(end.y, 0, accuracy: 0.001)               // 17° → 0°
        let diagonal = AnnotationMetrics.snapped45(from: .zero, to: CGPoint(x: 100, y: 80))
        XCTAssertEqual(diagonal.x, diagonal.y, accuracy: 0.001) // 38° → 45°
        XCTAssertEqual(hypot(diagonal.x, diagonal.y), hypot(100, 80), accuracy: 0.001)
        let square = AnnotationMetrics.squareRect(from: CGPoint(x: 50, y: 50), to: CGPoint(x: 10, y: 80))
        XCTAssertEqual(square, CGRect(x: 10, y: 50, width: 40, height: 40))
    }

    func testHitTestRespectsZOrderAndRectangleIsHollow() {
        var s = state()
        s = s.addingAnnotation(.highlight(CGRect(x: 100, y: 100, width: 300, height: 200)), colorIndex: 3)!.state
        let rect = s.addingAnnotation(.rectangle(CGRect(x: 150, y: 150, width: 100, height: 100)), colorIndex: 1)!
        s = rect.state
        // Tepi kotak (di atas sorot) menang; bagian dalam kotak jatuh ke sorot di bawahnya.
        XCTAssertEqual(s.hitItem(at: CGPoint(x: 150, y: 200), tolerance: 4), rect.item)
        let inside = s.hitItem(at: CGPoint(x: 200, y: 200), tolerance: 4)
        XCTAssertNotNil(inside)
        XCTAssertNotEqual(inside, rect.item)
        XCTAssertNil(s.hitItem(at: CGPoint(x: 900, y: 900), tolerance: 4))
    }

    func testMovingAndRecoloringNewShapes() {
        var s = state()
        let arrow = s.addingAnnotation(.arrow(from: CGPoint(x: 100, y: 100), to: CGPoint(x: 200, y: 150)), colorIndex: 1)!
        s = arrow.state.moving(arrow.item, by: CGSize(width: 10, height: 20))
        guard case .arrow(let from, let to)? = s.annotations.first?.kind else { return XCTFail() }
        XCTAssertEqual(from, CGPoint(x: 110, y: 120)); XCTAssertEqual(to, CGPoint(x: 210, y: 170))
        s = s.recoloring(arrow.item, to: 2)
        XCTAssertEqual(s.annotations.first?.colorIndex, 2)
    }

    func testFinalRenderDrawsAnnotationsInColorAndOutsideSourceUntouched() throws {
        let size = CGSize(width: 400, height: 300)
        let ctx = CGContext(data: nil, width: 400, height: 300, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1)); ctx.fill(CGRect(origin: .zero, size: size))
        let source = ctx.makeImage()!
        var s = EditorState(imageSize: size)
        s = s.addingAnnotation(.highlight(CGRect(x: 50, y: 50, width: 100, height: 60)), colorIndex: 1)!.state
        s = s.addingAnnotation(.rectangle(CGRect(x: 250, y: 150, width: 100, height: 100)), colorIndex: 2)!.state
        let out = try XCTUnwrap(EditorRenderer.render(source, state: s, applyCrop: true, drawsAnnotations: true))
        func pixel(_ x: Int, _ y: Int) -> [UInt8] {
            let c = CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                              space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            c.draw(out, in: CGRect(x: -x, y: -(out.height - 1 - y), width: out.width, height: out.height))
            let p = c.data!.assumingMemoryBound(to: UInt8.self); return [p[0], p[1], p[2]]
        }
        XCTAssertEqual(pixel(10, 10), [255, 255, 255], "di luar anotasi tetap putih")
        let hl = pixel(100, 80)                                  // sorot merah × putih (multiply): hijau/biru turun
        XCTAssertGreaterThan(hl[0], 200); XCTAssertLessThan(hl[1], 230)
        let edge = pixel(250, 200)                               // garis kotak biru
        XCTAssertLessThan(edge[0], 120); XCTAssertGreaterThan(edge[2], 180)
    }
}
