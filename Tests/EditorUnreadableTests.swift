import XCTest
@testable import RedactSnap

/// Jalur OCR gagal → editor: gambar asli tidak boleh keluar tanpa sensor manual.
@MainActor
final class EditorUnreadableTests: XCTestCase {
    private func makeImage(width: Int = 400, height: Int = 300) throws -> CGImage {
        let context = try XCTUnwrap(CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                              space: CGColorSpaceCreateDeviceRGB(),
                                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        return try XCTUnwrap(context.makeImage())
    }

    private func makeDocument() throws -> EditorDocument {
        EditorDocument(source: try makeImage(), mode: .live, scale: 1, regions: [], historyEntryID: nil,
                       bakedCount: 0, isTextUnreadable: true)
    }

    func testUnreadableHUDOffersEditButNothingToDrag() throws {
        let model = HUDModel(unreadable: try makeImage(), scale: 2)
        XCTAssertTrue(model.canEdit)
        XCTAssertNil(model.image, "gambar yang belum disensor tidak ditampilkan")
        XCTAssertNil(model.dragContent)
        model.sourceApp = "Safari"
        let handoff = try XCTUnwrap(model.handOffToEditor())
        XCTAssertEqual(handoff.sourceApp, "Safari")
        XCTAssertTrue(handoff.isTextUnreadable)
        XCTAssertEqual(handoff.scale, 2)
        XCTAssertFalse(model.canEdit, "HUD tidak lagi memegang gambar")
    }

    func testStatusWithoutImageHasNoEdit() {
        XCTAssertFalse(HUDModel(status: .unreadable).canEdit)
        XCTAssertFalse(HUDModel(status: .failed).canEdit)
    }

    func testTooLargeUnreadableCaptureHasNoEdit() throws {
        XCTAssertFalse(HUDModel(unreadable: try makeImage(width: EditorLimits.maxSide + 1, height: 1), scale: 1).canEdit)
    }

    func testNothingLeavesTheEditorBeforeManualRedaction() async throws {
        let document = try makeDocument()
        XCTAssertFalse(document.canFinish)
        let blocked = await document.renderFinal()
        XCTAssertNil(blocked)
        document.addShape(.arrow(from: .zero, to: CGPoint(x: 100, y: 100)))
        XCTAssertFalse(document.canFinish, "anotasi bukan sensor")
        document.addRedaction(CGRect(x: 50, y: 50, width: 80, height: 40))
        XCTAssertTrue(document.canFinish)
        let output = await document.renderFinal()
        XCTAssertEqual(output?.redactionCount, 1)
        document.undo()
        XCTAssertFalse(document.canFinish)
    }

    func testPendingCropThatDropsTheOnlyRedactionIsBlocked() async throws {
        let document = try makeDocument()
        document.addRedaction(CGRect(x: 10, y: 10, width: 40, height: 40))
        document.selectTool(.crop)
        document.cropDraft = CGRect(x: 200, y: 150, width: 100, height: 100)
        let output = await document.renderFinal()
        XCTAssertNil(output)
    }

    func testCopyTextIsOff() throws {
        let document = try makeDocument()
        document.selectTool(.text)
        XCTAssertEqual(document.tool, .select)
        document.copyAllText()
        XCTAssertEqual(document.tool, .select)
        XCTAssertFalse(document.pendingCopyAll)
    }

    func testMarkerKeepsItsWidthWhenResizedThroughSelect() throws {
        let document = try makeDocument()
        document.addStroke([CGPoint(x: 10, y: 10), CGPoint(x: 200, y: 10)], marker: true)
        let id = EditorItemID.annotation(try XCTUnwrap(document.state.annotations.first).id)
        let width = try XCTUnwrap(document.state.strokeWidth(of: id))
        document.selection = id
        XCTAssertEqual(document.sizeValue, 1, accuracy: 0.001)
        document.beginDrag()
        document.sizeValue = 2
        document.endDrag()
        XCTAssertEqual(try XCTUnwrap(document.state.strokeWidth(of: id)), width * 2, accuracy: 0.01)
        document.sizeValue = 1      // tanpa sesi seret (slider lewat keyboard)
        XCTAssertEqual(try XCTUnwrap(document.state.strokeWidth(of: id)), width, accuracy: 0.01)
    }

    func testCanvasDescriptionNamesSelectionAndAnnotations() throws {
        let document = try makeDocument()
        XCTAssertEqual(document.canvasDescription, "Screenshot, 0 areas redacted")
        document.addShape(.arrow(from: .zero, to: CGPoint(x: 100, y: 100)))
        document.setStyle(.blur)
        document.addRedaction(CGRect(x: 50, y: 50, width: 80, height: 40))
        XCTAssertEqual(document.canvasDescription, "Screenshot, 1 area redacted, 1 annotation. Selected: Blur box")
    }
}
