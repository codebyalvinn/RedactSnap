import SwiftUI

/// Latar kaca dengan dua gumpalan warna lembut yang bergeser pelan.
struct GlassBackdrop: View {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @State private var isDrifting = false

    var body: some View {
        ZStack {
            if reduceTransparency || AccessibilityOverrides.reduceTransparency {
                Color(nsColor: .windowBackgroundColor)
            } else {
                VisualEffectView(material: .popover, cornerRadius: 0)
                blob(.purple, size: 260, x: isDrifting ? -90 : -150, y: isDrifting ? -190 : -140)
                blob(.blue, size: 240, x: isDrifting ? 150 : 100, y: isDrifting ? 120 : 190)
                blob(.pink, size: 180, x: isDrifting ? 120 : 170, y: isDrifting ? -150 : -210)
            }
        }
        .ignoresSafeArea()
        .onAppear {
            guard !Motion.isReduced else { return }
            withAnimation(.easeInOut(duration: 6).repeatForever(autoreverses: true)) {
                isDrifting = true
            }
        }
    }

    private func blob(_ color: Color, size: CGFloat, x: CGFloat, y: CGFloat) -> some View {
        // Gradien radial: lembut tanpa biaya filter blur.
        Circle()
            .fill(RadialGradient(colors: [color.opacity(0.28), color.opacity(0)],
                                 center: .center, startRadius: 0, endRadius: size / 2))
            .frame(width: size, height: size)
            .offset(x: x, y: y)
            .allowsHitTesting(false)
    }
}
