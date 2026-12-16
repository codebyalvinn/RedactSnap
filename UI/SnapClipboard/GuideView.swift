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

    private let general: [Shortcut] = [
        Shortcut(id: "area", keys: ["⌘", "⇧", "X"], detail: "Select an area and blur secrets"),
        Shortcut(id: "recall", keys: ["⌥", "⌘", "X"], detail: "Recall your latest snaps"),
        Shortcut(id: "browse", keys: ["←", "→"], detail: "Browse snaps; ↩ copies, ⌫ deletes, E edits"),
        Shortcut(id: "cancel", keys: ["Esc"], detail: "Cancel the selection (right-click works too)"),
        Shortcut(id: "toggle", keys: ["Click"], detail: "A box on the preview: blur or unblur it"),
        Shortcut(id: "drag", keys: ["Drag"], detail: "The preview into any app"),
        Shortcut(id: "paste", keys: ["⌘", "V"], detail: "Paste the redacted image anywhere"),
        Shortcut(id: "undo", keys: ["⌘", "Z"], detail: "Undo a delete or an edit; ⇧⌘Z redoes it")
    ]

    /// Sama dengan `EditorShortcuts` (CLAUDE.md §1.2, "Pintasan editor aktual").
    private let editor: [Shortcut] = [
        Shortcut(id: "select", keys: ["V", "C"], detail: "Select, crop"),
        Shortcut(id: "box", keys: ["B"], detail: "Redact box; ⇧B switches style"),
        Shortcut(id: "privacy", keys: ["X", "S"], detail: "Privacy pen, redact text"),
        Shortcut(id: "text", keys: ["T"], detail: "Copy text; ⇧⌘C copies all of it"),
        Shortcut(id: "pen", keys: ["P", "M"], detail: "Pen, marker"),
        Shortcut(id: "shapes", keys: ["A", "R", "H"], detail: "Arrow, rectangle, highlight"),
        Shortcut(id: "picker", keys: ["I"], detail: "Color picker"),
        Shortcut(id: "colors", keys: ["1", "–", "5"], detail: "Annotation color"),
        Shortcut(id: "nudge", keys: ["←", "→"], detail: "Nudge the selected item; ⇧ moves 10 px"),
        Shortcut(id: "zoom", keys: ["⌘", "+"], detail: "Zoom; ⌘− out, ⌘0 fit, ⌘1 100%"),
        Shortcut(id: "copy", keys: ["⌘", "C"], detail: "Copy the result and keep editing"),
        Shortcut(id: "done", keys: ["⌘", "↩"], detail: "Done; ⌘W closes")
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
            rows(general)
            Text("In the editor")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.secondary)
                .accessibilityAddTraits(.isHeader)
            rows(editor)
        }
        .padding(14)
        .frame(width: Self.width, alignment: .leading)
        .background(MenuPanelBackground())
        .onHover(perform: onHover)
    }

    private func rows(_ shortcuts: [Shortcut]) -> some View {
        VStack(alignment: .leading, spacing: 7) {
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
                .accessibilityElement(children: .combine)
            }
        }
    }
}
