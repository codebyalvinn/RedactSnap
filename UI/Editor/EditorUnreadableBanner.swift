import SwiftUI

/// Dibuka dari HUD yang gagal membaca teks: belum ada yang disensor, jadi Done menunggu sensor manual.
struct EditorUnreadableBanner: View {
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundColor(Brand.warning).accessibilityHidden(true)
            Text("Text couldn't be read. Add blur manually.").fontWeight(.medium)
            Spacer(minLength: 0)
        }
        .font(.system(size: 12))
        .padding(.leading, 84)
        .padding(.trailing, 12)
        .frame(height: 28)
        .background(Brand.warning.opacity(0.16))
        .accessibilityElement(children: .combine)
    }
}
