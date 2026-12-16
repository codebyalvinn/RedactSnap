import XCTest
@testable import RedactSnap

/// Geser keyboard ditunda 0,5 dtk menjadi satu langkah undo; perubahan lain di jendela itu tidak boleh hilang.
@MainActor
final class EditorNudgeTests: XCTestCase {
    private func makeDocument() throws -> EditorDocument {
        let context = try XCTUnwrap(CGContext(data: nil, width: 400, height: 300, bitsPerComponent: 8, bytesPerRow: 0,
                                              space: CGColorSpaceCreateDeviceRGB(),
                                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        let document = EditorDocument(source: try XCTUnwrap(context.makeImage()), mode: .committed, scale: 1, regions: [],
                                      historyEntryID: nil, bakedCount: 0)
        document.addRedaction(CGRect(x: 50, y: 50, width: 80, height: 40))
        XCTAssertNotNil(document.selection)
        document.nudgeSelection(dx: 10, dy: 0)
        return document
    }

    private func settle() async throws { try await Task.sleep(nanoseconds: 700_000_000) }

    func testStyleChangeKeepsNudgedPosition() async throws {
        let document = try makeDocument()
        document.setStyle(.solidBar)
        try await settle()
        XCTAssertEqual(document.state.redactions.first?.rect.minX, 60)
        XCTAssertEqual(document.state.redactions.first?.style, .solidBar)
    }

    func testDeletedBoxStaysDeleted() async throws {
        let document = try makeDocument()
        document.deleteSelection()
        try await settle()
        XCTAssertTrue(document.state.redactions.isEmpty)
    }

    func testBoxAddedAfterNudgeSurvives() async throws {
        let document = try makeDocument()
        document.addRedaction(CGRect(x: 200, y: 100, width: 80, height: 40))
        try await settle()
        XCTAssertEqual(document.state.redactions.count, 2)
        let output = await document.renderFinal()
        XCTAssertEqual(output?.redactionCount, 2)
    }

    func testUndoRightAfterNudgeOnlyUndoesNudge() async throws {
        let document = try makeDocument()
        document.undo()
        try await settle()
        XCTAssertEqual(document.state.redactions.map(\.rect.minX), [50])
        document.redo()
        XCTAssertEqual(document.state.redactions.map(\.rect.minX), [60])
    }

    func testMouseDragRightAfterNudgeIsNotCutShort() async throws {
        let document = try makeDocument()
        let item = try XCTUnwrap(document.selection)
        document.beginDrag()
        document.updateDrag(document.state.moving(item, by: CGSize(width: 5, height: 0)))
        try await settle()     // timer geser lama tidak boleh menutup seretan ini
        document.updateDrag(document.state.moving(item, by: CGSize(width: 5, height: 0)))
        document.endDrag()
        XCTAssertEqual(document.state.redactions.first?.rect.minX, 70)
        document.undo()
        XCTAssertEqual(document.state.redactions.first?.rect.minX, 60)
    }

    func testRepeatedNudgesAreOneUndoStep() throws {
        let document = try makeDocument()
        document.nudgeSelection(dx: 10, dy: 0)
        XCTAssertTrue(document.hasChanges)
        document.undo()
        XCTAssertEqual(document.state.redactions.first?.rect.minX, 50)
    }
}
