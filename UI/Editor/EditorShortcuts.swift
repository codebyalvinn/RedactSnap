import CoreGraphics

/// Pemetaan tombol → perintah (tabel di CLAUDE.md §1.2). Murni: tidak tahu keadaan editor.
enum EditorShortcuts {
    /// Tombol tanpa ⌘/⌥/⌃.
    static func plain(keyCode: UInt16, characters: String?, shift: Bool) -> EditorCommand? {
        let step: CGFloat = shift ? 10 : 1
        switch keyCode {
        case 51, 117: return .delete                // ⌫ / ⌦
        case 53: return .escape
        case 36, 76: return .confirm                // ↩
        case 123: return .nudge(dx: -step, dy: 0)
        case 124: return .nudge(dx: step, dy: 0)
        case 125: return .nudge(dx: 0, dy: step)
        case 126: return .nudge(dx: 0, dy: -step)
        default: break
        }
        switch characters?.lowercased() {
        case "v": return .tool(.select)
        case "c": return .tool(.crop)
        case "b": return shift ? .cycleStyle : .tool(.box)
        case "x": return .tool(.privacy)
        case "s": return .tool(.textBlur)
        case "t": return .tool(.text)
        case "p": return .tool(.pen)
        case "m": return .tool(.marker)
        case "a": return .tool(.arrow)
        case "r": return .tool(.rectangle)
        case "h": return .tool(.highlight)
        case "i": return .tool(.picker)
        case "1": return .color(1)
        case "2": return .color(2)
        case "3": return .color(3)
        case "4": return .color(4)
        case "5": return .color(5)
        default: return nil
        }
    }

    /// Tombol bersama ⌘.
    static func command(keyCode: UInt16, characters: String?, shift: Bool) -> EditorCommand? {
        if keyCode == 36 || keyCode == 76 { return .done }
        switch characters?.lowercased() {
        case "z": return shift ? .redo : .undo
        case "w": return .close
        case "c": return shift ? .copyAllText : .copy
        case "a": return .selectAll
        case "=", "+": return .zoomIn
        case "-": return .zoomOut
        case "0": return .zoomToFit
        case "1": return .zoomToActualSize
        default: return nil
        }
    }
}
