import XCTest
@testable import RedactSnap

@MainActor
final class SelectionViewTests: XCTestCase {
    /// Merender layer tree ke bitmap 1x lalu membaca alpha satu titik (origin kiri-bawah).
    private func alpha(of view: SelectionView, at point: CGPoint) throws -> CGFloat {
        let size = view.bounds.size
        let context = try XCTUnwrap(CGContext(
            data: nil, width: Int(size.width), height: Int(size.height),
            bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        try XCTUnwrap(view.layer).render(in: context)
        let data = try XCTUnwrap(context.data).assumingMemoryBound(to: UInt8.self)
        let row = Int(size.height) - 1 - Int(point.y)
        return CGFloat(data[row * context.bytesPerRow + Int(point.x) * 4 + 3]) / 255
    }

    func testWholeScreenIsDimmedBeforeDragging() throws {
        let view = SelectionView(frame: CGRect(x: 0, y: 0, width: 200, height: 100))
        XCTAssertEqual(try alpha(of: view, at: CGPoint(x: 100, y: 50)), 0.25, accuracy: 0.01)
    }

    func testSelectionIsClearAndSurroundingsStayDimmed() throws {
        let view = SelectionView(frame: CGRect(x: 0, y: 0, width: 200, height: 100))
        view.selection = CGRect(x: 50, y: 40, width: 100, height: 40)
        XCTAssertEqual(try alpha(of: view, at: CGPoint(x: 100, y: 60)), 0, accuracy: 0.01)
        XCTAssertEqual(try alpha(of: view, at: CGPoint(x: 10, y: 90)), 0.25, accuracy: 0.01)
    }
}
