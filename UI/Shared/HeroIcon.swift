import SwiftUI

/// Ikon besar berlatar biru muda di atas jendela lisensi.
struct HeroIcon: View {
    let systemName: String
    var tint: Color = Brand.blue

    @State private var hasAppeared = false

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: 30, weight: .semibold))
            .foregroundColor(tint)
            .frame(width: 68, height: 68)
            .background(tint.opacity(0.13), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(tint.opacity(0.22), lineWidth: 0.5))
            .scaleEffect(hasAppeared ? 1 : 0.7)
            .opacity(hasAppeared ? 1 : 0)
            .accessibilityHidden(true)
            .onAppear {
                withAnimation(Motion.spring) {
                    hasAppeared = true
                }
            }
    }
}
