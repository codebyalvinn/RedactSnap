import SwiftUI

/// Panduan pintasan: jendela kecil di samping tombol Guide.
struct GuideView: View {
    static let width: CGFloat = 340

    var onHover: (Bool) -> Void = { _ in }

    private struct Shortcut: Identifiable {
        let id: String
        let keys: [String]
        let detail: String
    }

    private let shortcuts: [Shortcut] = [
        Shortcut(id: "area", keys: ["⌘", "⇧", "X"], detail: "Select an area and blur secrets"),
        Shortcut(id: "recall", keys: ["⌥", "⌘", "X"], detail: "Recall your latest snaps"),
        Shortcut(id: "browse", keys: ["←", "→"], detail: "Browse snaps; ↩ copies, ⌫ deletes"),
        Shortcut(id: "cancel", keys: ["Esc"], detail: "Cancel the selection (right-click works too)"),
        Shortcut(id: "toggle", keys: ["Click"], detail: "A box on the preview: blur or unblur it"),
        Shortcut(id: "drag", keys: ["Drag"], detail: "The preview into any app"),
        Shortcut(id: "paste", keys: ["⌘", "V"], detail: "Paste the redacted image anywhere"),
        Shortcut(id: "undo", keys: ["⌘", "Z"], detail: "Undo a delete in Snap Clipboard"),
        Shortcut(id: "redo", keys: ["⇧", "⌘", "Z"], detail: "Redo it")
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "keyboard")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Brand.blue)
                    .accessibilityHidden(true)
                Text("Shortcut Guide")
                    .font(.system(size: 13, weight: .semibold))
            }
            VStack(alignment: .leading, spacing: 9) {
                ForEach(shortcuts) { shortcut in
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        HStack(spacing: 3) {
                            ForEach(Array(shortcut.keys.enumerated()), id: \.offset) { _, key in
                                KeyCap(text: key)
                            }
                        }
                        .frame(width: 92, alignment: .leading)
                        Text(shortcut.detail)
                            .font(.system(size: 12))
                            .foregroundColor(.primary.opacity(0.85))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .padding(14)
        .frame(width: Self.width, alignment: .leading)
        .background(MenuPanelBackground())
        .onHover(perform: onHover)
    }
}
