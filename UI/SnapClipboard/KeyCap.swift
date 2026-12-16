import SwiftUI

/// Satu tombol keyboard di Guide.
struct KeyCap: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold, design: .rounded))
            .foregroundColor(Brand.blue)
            .padding(.horizontal, text.count > 1 ? 6 : 5)
            .frame(minWidth: 20, minHeight: 20)
            .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Brand.blue.opacity(0.12)))
            .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(Brand.blue.opacity(0.25), lineWidth: 0.5))
    }
}
