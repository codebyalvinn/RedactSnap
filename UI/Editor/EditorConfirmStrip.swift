import SwiftUI

/// Pengganti toolbar saat Cancel dengan perubahan. Tanpa NSAlert.
struct EditorConfirmStrip: View {
    let onKeepEditing: () -> Void
    let onDiscard: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Spacer().frame(width: 72)
            Image(systemName: "exclamationmark.triangle.fill").foregroundColor(Brand.warning).accessibilityHidden(true)
            Text("Discard edits?").font(.system(size: 13, weight: .semibold))
            Spacer()
            Button("Keep Editing", action: onKeepEditing)
                .buttonStyle(CapsuleButtonStyle(isPrimary: true))
            Button("Discard", action: onDiscard)
                .buttonStyle(CapsuleButtonStyle())
        }
        .padding(.horizontal, 12)
        .frame(height: 44)
    }
}
