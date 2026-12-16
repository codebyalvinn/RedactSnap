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
            toolButton(.select, symbol: "cursorarrow", name: "Select", key: "V")
            toolButton(.crop, symbol: "crop", name: "Crop", key: "C")
            divider
            toolButton(.box, symbol: "rectangle.dashed", name: "Redact box (Blur, Pixelate, Solid Bar)", key: "B")
            toolButton(.privacy, symbol: "eye.slash", name: "Privacy pen (blur)", key: "X")
            toolButton(.textBlur, symbol: textBlurSymbol, name: "Redact text (select words to hide)", key: "S")
            divider
            toolButton(.pen, symbol: "pencil.tip", name: "Pen", key: "P")
            toolButton(.marker, symbol: markerSymbol, name: "Marker", key: "M")
            divider
            toolButton(.text, symbol: "text.viewfinder", name: "Copy text", key: "T")
            toolButton(.picker, symbol: "eyedropper", name: "Color picker (copy HEX or RGB)", key: "I")
            Spacer(minLength: 8)
            iconButton("arrow.uturn.backward", name: "Undo", key: "⌘Z", enabled: document.canUndo) { document.undo() }
            iconButton("arrow.uturn.forward", name: "Redo", key: "⇧⌘Z", enabled: document.canRedo) { document.redo() }
            Button("Cancel", action: onCancel)
                .buttonStyle(CapsuleButtonStyle())
                .accessibilityLabel("Cancel")
            Button("Done", action: onDone)
                .buttonStyle(CapsuleButtonStyle(isPrimary: true))
                .disabled(document.isSaving || !document.canFinish)
                .accessibilityLabel("Done, copy and save")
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

    private func toolButton(_ tool: EditorTool, symbol: String, name: String, key: String) -> some View {
        let isActive = document.tool == tool
        return Button { document.selectTool(tool) } label: {
            Image(systemName: symbol)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(isActive ? .white : .primary)
                .frame(width: 28, height: 28)
                .background(Capsule().fill(isActive ? Brand.blue : Color.clear))
        }
        .buttonStyle(.plain)
        .help("\(name) (\(key))")
        .accessibilityLabel("\(name), \(key)")
        .accessibilityAddTraits(isActive ? .isSelected : [])
    }

    private func iconButton(_ symbol: String, name: String, key: String, enabled: Bool,
                            action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .medium))
                .frame(width: 28, height: 28)
        }
        .buttonStyle(.plain)
        .opacity(enabled ? 1 : 0.35)
        .disabled(!enabled)
        .help("\(name) (\(key))")
        .accessibilityLabel(name)
    }
}
