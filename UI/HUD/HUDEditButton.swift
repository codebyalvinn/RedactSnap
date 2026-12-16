import SwiftUI

/// Tombol Edit (`pencil`) di header Quick-HUD, kiri dari `[×]`. Nonaktif selama render toggle berjalan.
struct HUDEditButton: View {
    let isEnabled: Bool
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: "pencil")
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.secondary)
                .frame(width: 20, height: 20)
                .background(Circle().fill(Color.primary.opacity(isHovered && isEnabled ? 0.1 : 0)))
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.4)
        .onHover { isHovered = $0 }
        .help(isEnabled ? "Edit (crop, adjust blur)" : "Edit is unavailable right now")
        .accessibilityLabel("Edit")
        .accessibilityHint("Opens the editor to crop or add blur")
    }
}
