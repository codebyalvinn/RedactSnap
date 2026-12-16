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
            if document.isTextUnreadable { EditorUnreadableBanner() }
            Divider().opacity(0.5)
            EditorCanvas(document: document)
                .overlay(alignment: .topTrailing) {
                    // Saat slider tampil, petunjuk pintasan ada di sini: tepat di bawah slider, di dalam area gambar.
                    if document.showsSizeControl, document.hoveredHint != nil {
                        ShortcutHintView(hint: document.hoveredHint)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(.ultraThinMaterial))
                            .overlay(Capsule().stroke(Color.primary.opacity(0.12), lineWidth: 0.5))
                            .padding(.top, 8)
                            .padding(.trailing, 12)
                            .allowsHitTesting(false)
                    }
                }
                .accessibilityElement()
                .accessibilityLabel(document.canvasDescription)
                .accessibilityAddTraits(.isImage)
            Divider().opacity(0.5)
            EditorStatusBar(document: document)
        }
        .background(GlassBackdrop())
        .ignoresSafeArea()
        .onChange(of: document.flashCount) { _ in flash() }
        .onChange(of: document.selection) { if let item = $0 { Announcer.announce("\(document.describe(item)) selected") } }
        .onChange(of: document.message) { if let text = $0 { Announcer.announce(text) } }
    }

    private func requestCancel() {
        if document.hasChanges { document.isConfirmingDiscard = true } else { onCancel() }
    }

    /// Header berkedip (pudar warna, tanpa gerak) bila snap lain diminta dibuka saat ada perubahan.
    private func flash() {
        withAnimation(.easeOut(duration: 0.12)) { isFlashing = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            withAnimation(.easeIn(duration: 0.25)) { isFlashing = false }
        }
    }
}
