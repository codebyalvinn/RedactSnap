import SwiftUI

/// Jembatan SwiftUI → kanvas.
struct EditorCanvas: NSViewRepresentable {
    @ObservedObject var document: EditorDocument

    func makeNSView(context: Context) -> EditorCanvasView {
        let view = EditorCanvasView()
        view.document = document
        return view
    }

    func updateNSView(_ view: EditorCanvasView, context: Context) {
        view.document = document
        view.refresh()
    }
}
