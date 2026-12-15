import SwiftUI

/// Isi jendela editor: toolbar (atau strip konfirmasi), kanvas, status bar.
struct EditorView: View {
    @ObservedObject var document: EditorDocument
    let onCancel: () -> Void
    let onDone: () -> Void

    @State private var isFlashing = false

    var body: some View {
        VStack(spacing: 0) {
            Group {
                if document.isConfirmingDiscard {
                    EditorConfirmStrip(onKeepEditing: { document.isConfirmingDiscard = false },
                                       onDiscard: onCancel)
                } else {
                    EditorToolbar(document: document, onCancel: requestCancel, onDone: onDone)
                }
            }
            .background(isFlashing ? Brand.blue.opacity(0.25) : Color.clear)
            EditorOptionsBar(document: document)
            Divider().opacity(0.5)
            EditorCanvas(document: document)
                .accessibilityElement()
                .accessibilityLabel(canvasDescription)
                .accessibilityAddTraits(.isImage)
            Divider().opacity(0.5)
            EditorStatusBar(document: document)
        }
        .background(GlassBackdrop())
        .ignoresSafeArea()
        .onChange(of: document.flashCount) { _ in flash() }
    }

    private var canvasDescription: String {
        let total = document.state.activeRedactionCount + (document.mode == .committed ? document.bakedCount : 0)
        return "Screenshot, \(total) areas redacted"
    }

    private func requestCancel() {
        if document.hasChanges { document.isConfirmingDiscard = true } else { onCancel() }
    }

    /// Header berkedip bila snap lain diminta dibuka saat ada perubahan.
    private func flash() {
        guard !Motion.isReduced else { return }
        withAnimation(.easeOut(duration: 0.12)) { isFlashing = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            withAnimation(.easeIn(duration: 0.25)) { isFlashing = false }
        }
    }
}
