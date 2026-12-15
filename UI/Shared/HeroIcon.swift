import SwiftUI

/// Ikon besar bergradasi di atas jendela lisensi.
struct HeroIcon: View {
    let systemName: String
    var colors: [Color] = [.purple, .blue]

    @State private var hasAppeared = false

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: 30, weight: .semibold))
            .foregroundColor(.white)
            .frame(width: 68, height: 68)
            .background(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing),
                        in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .rotationEffect(.degrees(hasAppeared ? -4 : -24))
            .scaleEffect(hasAppeared ? 1 : 0.6)
            .shadow(color: colors[0].opacity(0.35), radius: 12, y: 6)
            .accessibilityHidden(true)
            .onAppear {
                withAnimation(Motion.spring) {
                    hasAppeared = true
                }
            }
    }
}
