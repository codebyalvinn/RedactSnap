import XCTest
@testable import RedactSnap

final class EditHistoryTests: XCTestCase {
    func testPushUndoRedo() {
        var history = EditHistory(0)
        XCTAssertFalse(history.canUndo)
        history.push(1); history.push(2)
        XCTAssertEqual(history.present, 2)
        history.undo()
        XCTAssertEqual(history.present, 1)
        XCTAssertTrue(history.canRedo)
        history.redo()
        XCTAssertEqual(history.present, 2)
        XCTAssertFalse(history.canRedo)
    }

    func testPushAfterUndoDropsRedoBranch() {
        var history = EditHistory(0)
        history.push(1); history.push(2)
        history.undo()
        history.push(9)
        XCTAssertFalse(history.canRedo)
        XCTAssertEqual(history.present, 9)
        history.undo()
        XCTAssertEqual(history.present, 1)
    }

    func testEqualStateIsNotAStep() {
        var history = EditHistory(5)
        XCTAssertFalse(history.push(5))
        XCTAssertFalse(history.canUndo)
        XCTAssertFalse(history.hasChanges)
    }

    func testCapsAtOneHundredSteps() {
        var history = EditHistory(0)
        for value in 1...150 { history.push(value) }
        var undone = 0
        while history.undo() { undone += 1 }
        XCTAssertEqual(undone, EditHistory<Int>.maxSteps)
        // Langkah tertua dibuang: yang tersisa sebagai titik awal adalah 50, bukan 0.
        XCTAssertEqual(history.present, 50)
    }

    func testHasChangesReturnsToFalseAfterFullUndo() {
        var history = EditHistory(0)
        history.push(1)
        XCTAssertTrue(history.hasChanges)
        history.undo()
        XCTAssertFalse(history.hasChanges)
    }
}
