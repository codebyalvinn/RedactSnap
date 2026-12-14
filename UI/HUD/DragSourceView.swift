import SwiftUI

/// Lapisan mouse di atas pratinjau: klik = toggle kotak, seret = drag-out.
struct DragSourceView: NSViewRepresentable {
    let onClick: (CGPoint) -> Void
    let onHover: (CGPoint?) -> Void
    /// `nil` bila gambar belum boleh diseret.
    let dragContent: () -> (png: Data, preview: CGImage)?
    let onDragChanged: (Bool) -> Void

    func makeNSView(context: Context) -> DragSourceNSView {
        let view = DragSourceNSView()
        update(view)
        return view
    }

    func updateNSView(_ view: DragSourceNSView, context: Context) {
        update(view)
    }

    private func update(_ view: DragSourceNSView) {
        view.onClick = onClick
        view.onHover = onHover
        view.dragContent = dragContent
        view.onDragChanged = onDragChanged
    }
}
