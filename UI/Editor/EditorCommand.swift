import CoreGraphics

/// Perintah editor yang bisa dipicu keyboard.
enum EditorCommand: Equatable {
    case tool(EditorTool)
    case color(Int)
    case cycleStyle
    case delete
    case escape
    case confirm
    /// Geser item terpilih, piksel gambar.
    case nudge(dx: CGFloat, dy: CGFloat)
    case done, close
    case undo, redo
    case copy, copyAllText, selectAll
    case zoomIn, zoomOut, zoomToFit, zoomToActualSize
}
