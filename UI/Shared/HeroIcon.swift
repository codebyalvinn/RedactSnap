import SwiftUI

/// Ikon besar di atas modal izin dan jendela lisensi.
struct HeroIcon: View {
    let systemName: String
    var tint: Color = .accentColor

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: 30, weight: .medium))
            .foregroundColor(tint)
            .frame(width: 64, height: 64)
            .background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: Layout.hudCornerRadius, style: .continuous))
            .accessibilityHidden(true)
    }
}
