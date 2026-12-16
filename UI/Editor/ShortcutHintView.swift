import SwiftUI

/// Nama alat + tombol pintasannya (keycap) selama kursor di atas tombol toolbar editor.
struct ShortcutHintView: View {
    let hint: EditorDocument.ShortcutHint?

    var body: some View {
        if let hint {
            HStack(spacing: 6) {
                Text(hint.name).foregroundColor(.secondary)
                Text(hint.key)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(RoundedRectangle(cornerRadius: 5).fill(Color.primary.opacity(0.12)))
                    .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.primary.opacity(0.2), lineWidth: 0.5))
            }
            .font(.system(size: 12))
            .fixedSize()
            .transition(.opacity)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Shortcut: \(hint.name), \(hint.key)")
        }
    }
}
