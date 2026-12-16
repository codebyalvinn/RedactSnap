import SwiftUI

/// Toolbar 44 pt gaya Markup: alat di kiri, undo/redo, Cancel dan Done di kanan.
struct EditorToolbar: View {
    @ObservedObject var document: EditorDocument
    let onCancel: () -> Void
    let onDone: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            // Ruang untuk tombol lampu lalu lintas jendela.
            Spacer().frame(width: 72)
            toolButton(.select, symbol: "cursorarrow", name: "Select", key: "V", short: "Select")
            toolButton(.crop, symbol: "crop", name: "Crop", key: "C", short: "Crop")
            divider
            toolButton(.box, symbol: "rectangle.dashed", name: "Redact box, \(document.redactStyle.title) style", key: "B", short: "Redact box", hintKey: "B  ·  ⇧B style")
            toolButton(.privacy, symbol: "eye.slash", name: "Privacy pen (blur)", key: "X", short: "Privacy pen")
            toolButton(.textBlur, symbol: textBlurSymbol, name: "Redact text (select words to hide)", key: "S", short: "Redact text")
            divider
            toolButton(.pen, symbol: "pencil.tip", name: "Pen", key: "P", short: "Pen")
            toolButton(.marker, symbol: markerSymbol, name: "Marker", key: "M", short: "Marker")
            toolButton(.arrow, symbol: "arrow.up.right", name: "Arrow (⇧ for 45°)", key: "A", short: "Arrow")
            toolButton(.rectangle, symbol: "rectangle", name: "Rectangle (⇧ for square)", key: "R", short: "Rectangle")
            toolButton(.highlight, symbol: "square.fill", name: "Highlight", key: "H", short: "Highlight")
            divider
            toolButton(.text, symbol: "text.viewfinder", name: "Copy text", key: "T", short: "Copy text", hintKey: "T  ·  ⇧⌘C all")
            toolButton(.picker, symbol: "eyedropper", name: "Color picker (copy HEX or RGB)", key: "I", short: "Color picker")
            Spacer(minLength: 8)
            iconButton("arrow.uturn.backward", name: "Undo", key: "⌘Z", enabled: document.canUndo, hint: "Undo") { document.undo() }
            iconButton("arrow.uturn.forward", name: "Redo", key: "⇧⌘Z", enabled: document.canRedo, hint: "Redo") { document.redo() }
            Button("Cancel", action: onCancel)
                .buttonStyle(CapsuleButtonStyle())
                .trackToolbarHover { hover("Cancel", "Esc", $0) }
                .accessibilityLabel("Cancel, Escape")
            Button("Done", action: onDone)
                .buttonStyle(CapsuleButtonStyle(isPrimary: true))
                .trackToolbarHover { hover("Done", "↩", $0) }
                .disabled(document.isSaving || !document.canFinish)
                .accessibilityLabel("Done, copy and save, Return")
                .accessibilityHint(document.canFinish ? "" : "Add blur first")
        }
        .font(.system(size: 13))
        .padding(.horizontal, 12)
        .frame(height: 44)
    }

    private var textBlurSymbol: String {
        if #available(macOS 14, *) { return "text.redaction" }
        return "text.cursor"
    }

    private var markerSymbol: String {
        if #available(macOS 14, *) { return "highlighter" }
        return "pencil.line"
    }

    private var divider: some View {
        Rectangle().fill(Color.primary.opacity(0.15)).frame(width: 1, height: 18).padding(.horizontal, 3)
    }

    /// Menampilkan / menghapus petunjuk pintasan di bawah tombol Done.
    private func hover(_ name: String, _ key: String, _ inside: Bool) {
        let hint = EditorDocument.ShortcutHint(name: name, key: key)
        if inside { document.hoveredHint = hint } else if document.hoveredHint == hint { document.hoveredHint = nil }
    }

    private func toolButton(_ tool: EditorTool, symbol: String, name: String, key: String,
                            short: String, hintKey: String? = nil) -> some View {
        let isActive = document.tool == tool
        return Button { document.selectTool(tool) } label: {
            Image(systemName: symbol)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(isActive ? .white : .primary)
                .frame(width: 28, height: 28)
                .background(Capsule().fill(isActive ? Brand.fill : Color.clear))
        }
        .buttonStyle(.plain)
        .disabled(tool == .text && !document.canCopyText)
        .opacity(tool == .text && !document.canCopyText ? 0.35 : 1)
        .trackToolbarHover { hover(short, hintKey ?? key, $0) }
        .help("\(name) (\(key))")
        .accessibilityLabel("\(name), \(key)")
        .accessibilityAddTraits(isActive ? .isSelected : [])
    }

    private func iconButton(_ symbol: String, name: String, key: String, enabled: Bool, hint: String,
                            action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .medium))
                .frame(width: 28, height: 28)
        }
        .buttonStyle(.plain)
        .opacity(enabled ? 1 : 0.35)
        .trackToolbarHover { hover(hint, key, $0) }
        .disabled(!enabled)
        .help("\(name) (\(key))")
        .accessibilityLabel("\(name), \(key)")
    }
}
