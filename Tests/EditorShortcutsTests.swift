import XCTest
@testable import RedactSnap

final class EditorShortcutsTests: XCTestCase {
    private func plain(_ key: String, shift: Bool = false) -> EditorCommand? {
        EditorShortcuts.plain(keyCode: 0, characters: key, shift: shift)
    }

    private func command(_ key: String, shift: Bool = false) -> EditorCommand? {
        EditorShortcuts.command(keyCode: 0, characters: key, shift: shift)
    }

    func testEveryToolHasItsDocumentedKey() {
        let expected: [String: EditorTool] = ["v": .select, "c": .crop, "b": .box, "x": .privacy, "s": .textBlur, "t": .text,
                                              "p": .pen, "m": .marker, "a": .arrow, "r": .rectangle, "h": .highlight, "i": .picker]
        for (key, tool) in expected { XCTAssertEqual(plain(key), .tool(tool), key) }
        XCTAssertEqual(plain("V"), .tool(.select), "Caps Lock tidak mengubah pintasan")
    }

    func testShiftBCyclesStyleAndDigitsPickColors() {
        XCTAssertEqual(plain("B", shift: true), .cycleStyle)
        for index in 1...5 { XCTAssertEqual(plain("\(index)"), .color(index)) }
        XCTAssertNil(plain("6"))
        XCTAssertNil(plain("n"), "nomor langkah sudah dihapus")
    }

    func testSpecialKeys() {
        XCTAssertEqual(EditorShortcuts.plain(keyCode: 51, characters: nil, shift: false), .delete)
        XCTAssertEqual(EditorShortcuts.plain(keyCode: 117, characters: nil, shift: false), .delete)
        XCTAssertEqual(EditorShortcuts.plain(keyCode: 53, characters: nil, shift: false), .escape)
        XCTAssertEqual(EditorShortcuts.plain(keyCode: 36, characters: nil, shift: false), .confirm)
    }

    func testArrowsNudgeOnePixelOrTenWithShift() {
        XCTAssertEqual(EditorShortcuts.plain(keyCode: 123, characters: nil, shift: false), .nudge(dx: -1, dy: 0))
        XCTAssertEqual(EditorShortcuts.plain(keyCode: 125, characters: nil, shift: false), .nudge(dx: 0, dy: 1))
        XCTAssertEqual(EditorShortcuts.plain(keyCode: 126, characters: nil, shift: true), .nudge(dx: 0, dy: -10))
        XCTAssertEqual(EditorShortcuts.plain(keyCode: 124, characters: nil, shift: true), .nudge(dx: 10, dy: 0))
    }

    func testCommandKeys() {
        XCTAssertEqual(command("z"), .undo)
        XCTAssertEqual(command("Z", shift: true), .redo)
        XCTAssertEqual(command("c"), .copy)
        XCTAssertEqual(command("C", shift: true), .copyAllText)
        XCTAssertEqual(command("a"), .selectAll)
        XCTAssertEqual(command("w"), .close)
        XCTAssertEqual(command("="), .zoomIn)
        XCTAssertEqual(command("+", shift: true), .zoomIn)
        XCTAssertEqual(command("-"), .zoomOut)
        XCTAssertEqual(command("0"), .zoomToFit)
        XCTAssertEqual(command("1"), .zoomToActualSize)
        XCTAssertEqual(EditorShortcuts.command(keyCode: 36, characters: "\r", shift: false), .done)
        XCTAssertNil(command("q"))
    }
}
