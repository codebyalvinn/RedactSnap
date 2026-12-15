import SwiftUI

struct HUDCloseButton: View {
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark.circle.fill")
                .font(.system(size: 16))
                .symbolRenderingMode(.hierarchical)
                .foregroundColor(isHovered ? .primary : .secondary)
                .frame(width: 20, height: 20)
                .contentShape(Rectangle())
                .scaleEffect(isHovered && !Motion.isReduced ? 1.18 : 1)
        }
        .buttonStyle(.plain)
        .onHover { inside in withAnimation(Motion.spring) { isHovered = inside } }
        .accessibilityLabel("Close")
    }
}
