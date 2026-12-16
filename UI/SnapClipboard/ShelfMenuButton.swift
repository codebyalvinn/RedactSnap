import SwiftUI

/// Tombol `menu ›`: hover membuka flyout, klik mengunci.
struct ShelfMenuButton: View {
    @ObservedObject var model: ShelfModel
    @State private var isHovered = false

    var body: some View {
        Button(action: model.onMenuClick) {
            HStack(spacing: 3) {
                Text("menu")
                Image(systemName: "chevron.right").font(.system(size: 10, weight: .semibold))
            }
            .font(.system(size: 12, weight: .medium))
            .foregroundColor(Brand.blue)
            .padding(.horizontal, 9)
            .frame(height: 22)
            .background(Capsule().fill(Brand.blue.opacity(isHovered || model.isFlyoutOpen ? 0.16 : 0.08)))
        }
        .buttonStyle(.plain)
        .onHover { inside in
            isHovered = inside
            model.onMenuHover(inside)
        }
        .accessibilityLabel("Menu")
        .accessibilityHint("Shows actions, license, auto-delete, and the guide")
    }
}
