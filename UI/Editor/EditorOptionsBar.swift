import SwiftUI

/// Baris opsi 34 pt di bawah toolbar: gaya sensor, warna, atau aksi salin teks sesuai alat aktif.
struct EditorOptionsBar: View {
    @ObservedObject var document: EditorDocument

    private var showsStyle: Bool {
        document.tool == .box || document.tool == .textBlur || { if case .redaction = document.selection { return true } else { return false } }()
    }

    private var showsSize: Bool {
        if document.tool == .pen || document.tool == .marker || document.tool == .privacy { return true }
        if let item = document.selection, document.state.strokeWidth(of: item) != nil { return true }
        return false
    }

    private var showsColors: Bool {
        if document.tool == .pen || document.tool == .marker { return true }
        if case .annotation = document.selection { return true }
        return false
    }

    var body: some View {
        HStack(spacing: 10) {
            Spacer().frame(width: 72)
            content.lineLimit(1)
            Spacer(minLength: 0)
            if showsSize { sizeSlider.fixedSize().layoutPriority(1) }
            if document.selection != nil {
                Button("Delete") { document.deleteSelection() }
                    .buttonStyle(CapsuleButtonStyle())
                    .help("Delete selected (⌫)")
                    .accessibilityLabel("Delete selected item")
            }
            // Slot tetap: petunjuk muncul/hilang tanpa menggeser slider atau tombol lain.
            ZStack(alignment: .trailing) { Color.clear.frame(width: 176, height: 1); shortcutHint }
                .frame(width: 176, alignment: .trailing)
        }
        .font(.system(size: 12))
        .padding(.horizontal, 12)
        .frame(height: 34)
    }

    /// Di bawah tombol Done: nama alat dan tombol pintasannya selama kursor di atas tombol toolbar.
    @ViewBuilder private var shortcutHint: some View {
        if let hint = document.hoveredHint {
            HStack(spacing: 6) {
                Text(hint.name).foregroundColor(.secondary)
                Text(hint.key)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(RoundedRectangle(cornerRadius: 5).fill(Color.primary.opacity(0.12)))
                    .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.primary.opacity(0.2), lineWidth: 0.5))
            }
            .fixedSize()
            .transition(.opacity)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Shortcut: \(hint.name), \(hint.key)")
        }
    }

    @ViewBuilder private var content: some View {
        if document.tool == .picker {
            picker
        } else if document.tool == .text {
            Button("Copy All") { document.copyText(all: true) }
                .buttonStyle(CapsuleButtonStyle(isPrimary: true))
                .disabled(document.words.isEmpty)
                .accessibilityLabel("Copy all text")
            Text(textHint).foregroundColor(.secondary)
        } else if showsStyle {
            Picker("Style", selection: Binding(get: { document.redactStyle }, set: { document.setStyle($0) })) {
                Text("Blur").tag(RedactionStyle.blur)
                Text("Pixelate").tag(RedactionStyle.pixelate)
                Text("Solid Bar").tag(RedactionStyle.solidBar)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: 220)
            .accessibilityLabel("Redaction style")
            Text(document.tool == .textBlur ? textBlurHint : "Drag to cover an area")
                .foregroundColor(.secondary)
        } else if showsColors {
            colors
            Text(document.tool == .marker ? "Marker is see-through" : "Drag to draw").foregroundColor(.secondary)
        } else if document.tool == .privacy {
            Text("Paint over anything to blur it").foregroundColor(.secondary)
        } else if document.tool == .crop {
            Text("Drag the handles · Return to apply · Esc to cancel").foregroundColor(.secondary)
        } else {
            Text("Click a box to toggle blur · drag your own items to move them").foregroundColor(.secondary)
        }
    }

    private var sizeSlider: some View {
        HStack(spacing: 6) {
            Image(systemName: "circle.fill").font(.system(size: 5)).foregroundColor(.secondary)
            Slider(value: Binding(get: { document.sizeValue }, set: { document.sizeValue = $0 }),
                   in: EditorLimits.sizeRange,
                   onEditingChanged: { editing in if editing { document.beginDrag() } else { document.endDrag() } })
                .frame(width: 130)
                .accessibilityLabel("Stroke size")
            Image(systemName: "circle.fill").font(.system(size: 12)).foregroundColor(.secondary)
        }
        .help("Stroke size")
    }

    @ViewBuilder private var picker: some View {
        Picker("Format", selection: $document.pickerFormat) {
            Text("HEX").tag(ColorFormat.hex)
            Text("RGB").tag(ColorFormat.rgb)
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .frame(width: 100)
        .accessibilityLabel("Color format")
        if let color = document.hoverColor {
            RoundedRectangle(cornerRadius: 4)
                .fill(Color(red: Double(color.r) / 255, green: Double(color.g) / 255, blue: Double(color.b) / 255))
                .frame(width: 22, height: 16)
                .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.primary.opacity(0.3), lineWidth: 0.5))
            Text("\(color.hex)  ·  \(color.rgbText)")
                .font(.system(size: 12, design: .monospaced))
                .accessibilityLabel("Color under cursor \(color.hex)")
            Button("Copy") { document.copyPickedColor() }
                .buttonStyle(CapsuleButtonStyle(isPrimary: true))
                .accessibilityLabel("Copy color")
        } else {
            Text("Hover over the image · click to copy the color").foregroundColor(.secondary)
        }
    }

    private var textBlurHint: String {
        switch document.textLoad {
        case .loading: return "Reading text…"
        case .empty: return "No text found"
        case .failed: return "Couldn't read text"
        default: return "Click a word or drag across words to redact them"
        }
    }

    private var textHint: String {
        switch document.textLoad {
        case .loading: return "Reading text…"
        case .empty: return "No text found"
        case .failed: return "Couldn't read text"
        default: return "Drag over words, then ⌘C · redacted text is never copied"
        }
    }

    private var active: Int { document.tool == .marker ? document.markerColor : document.penColor }

    private var colors: some View {
        HStack(spacing: 7) {
            ForEach(1...AnnotationPalette.count, id: \.self) { index in
                let rgb = AnnotationPalette.rgb(index)
                Button { document.setColor(index) } label: {
                    Circle()
                        .fill(Color(red: rgb.r, green: rgb.g, blue: rgb.b))
                        .frame(width: 16, height: 16)
                        .overlay(Circle().stroke(Color.primary.opacity(index == active ? 0.9 : 0.2), lineWidth: index == active ? 2 : 0.5))
                }
                .buttonStyle(.plain)
                .help("\(AnnotationPalette.names[index - 1]) (\(index))")
                .accessibilityLabel("\(AnnotationPalette.names[index - 1]) color")
                .accessibilityAddTraits(index == active ? .isSelected : [])
            }
        }
    }
}
