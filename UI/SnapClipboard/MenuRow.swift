import SwiftUI

/// Satu baris menu: ikon, judul, keterangan di kanan. Disorot biru muda saat hover.
struct MenuRow<Trailing: View>: View {
    let symbol: String
    let title: String
    var isHighlighted = false
    var isDisabled = false
    var action: (() -> Void)?
    @ViewBuilder var trailing: () -> Trailing

    @State private var isHovered = false

    var body: some View {
        let content = HStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(isDisabled ? .secondary : Brand.blue)
                .frame(width: 18)
                .accessibilityHidden(true)
            Text(title)
                .font(.system(size: 13))
                .foregroundColor(isDisabled ? .secondary : .primary)
            Spacer(minLength: 8)
            trailing()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Brand.blue.opacity((isHovered || isHighlighted) && !isDisabled ? 0.13 : 0))
        )
        .contentShape(Rectangle())
        .onHover { inside in withAnimation(Motion.fade) { isHovered = inside } }

        if let action, !isDisabled {
            Button(action: action) { content }.buttonStyle(.plain)
        } else {
            content
        }
    }
}

extension MenuRow where Trailing == EmptyView {
    init(symbol: String, title: String, isHighlighted: Bool = false, isDisabled: Bool = false,
         action: (() -> Void)? = nil) {
        self.init(symbol: symbol, title: title, isHighlighted: isHighlighted, isDisabled: isDisabled,
                  action: action) { EmptyView() }
    }
}
