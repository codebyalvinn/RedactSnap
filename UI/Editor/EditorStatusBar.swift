import SwiftUI

/// Status bar 24 pt: jumlah sensor di kiri, ukuran hasil di kanan.
struct EditorStatusBar: View {
    @ObservedObject var document: EditorDocument

    private var left: String {
        if let message = document.message { return message }
        switch document.mode {
        case .live:
            let auto = document.state.autoRegions.filter(\.isRedacted).count
            let notes = document.state.annotations.count
            return "\(auto) auto · \(document.state.redactions.count + document.state.privacyStrokes.count) added · \(notes) \(notes == 1 ? "annotation" : "annotations")"
        case .committed:
            return "Already redacted · \(document.state.redactions.count + document.state.privacyStrokes.count) added"
        }
    }

    var body: some View {
        HStack {
            Text(left).id(left).transition(.opacity)
            Spacer()
            zoomControls
            Text("\(Int(document.resultSize.width)) × \(Int(document.resultSize.height)) px")
                .padding(.leading, 10)
        }
        .font(.system(size: 11))
        .foregroundColor(.secondary)
        .padding(.horizontal, 14)
        .frame(height: 24)
        .animation(Motion.fade, value: left)
    }

    /// Zoom: − persen + dan Fit. Pinch / ⌘ + gulir / ⌘+ ⌘− ⌘0 ⌘1 juga bisa.
    private var zoomControls: some View {
        HStack(spacing: 2) {
            zoomButton("minus", name: "Zoom out", hint: "⌘−") { document.zoomOut() }
                .disabled(document.zoom <= 1.0001)
            Text("\(document.zoomPercent)%")
                .monospacedDigit()
                .frame(minWidth: 40)
                .accessibilityLabel("Zoom \(document.zoomPercent) percent")
            zoomButton("plus", name: "Zoom in", hint: "⌘+") { document.zoomIn() }
            Button("Fit") { document.zoomToFit() }
                .buttonStyle(.plain)
                .padding(.horizontal, 6)
                .disabled(document.zoom <= 1.0001)
                .help("Fit to window (⌘0)")
                .accessibilityLabel("Fit to window, ⌘0")
        }
    }

    private func zoomButton(_ symbol: String, name: String, hint: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 10, weight: .semibold)).frame(width: 18, height: 18)
        }
        .buttonStyle(.plain)
        .help("\(name) (\(hint))")
        .accessibilityLabel("\(name), \(hint)")
    }
}
