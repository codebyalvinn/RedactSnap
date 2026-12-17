import SwiftUI

/// Latar kaca bersih dengan dua semburat biru muda yang bergeser pelan.
struct GlassBackdrop: View {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @State private var isDrifting = false

    var body: some View {
        ZStack {
            if reduceTransparency || AccessibilityOverrides.reduceTransparency {
                Color(nsColor: .windowBackgroundColor)
            } else {
                VisualEffectView(material: .popover, cornerRadius: 0)
                Brand.paper
                glow(size: 300, opacity: 0.55, x: isDrifting ? -80 : -130, y: isDrifting ? -190 : -150)
                glow(size: 240, opacity: 0.32, x: isDrifting ? 150 : 110, y: isDrifting ? 170 : 210)
            }
        }
        .ignoresSafeArea()
        // Hanya semburat yang bergerak, dan baru setelah tata letak awal selesai. `withAnimation` berulang di
        // `onAppear` ikut menganimasikan tata letak jendela: seluruh isinya mengambang naik turun.
        .task {
            guard !Motion.isReduced else { return }
            isDrifting = true
        }
    }

    private func glow(size: CGFloat, opacity: Double, x: CGFloat, y: CGFloat) -> some View {
        // Gradien radial: lembut tanpa biaya filter blur.
        Circle()
            .fill(RadialGradient(colors: [Brand.lightBlue.opacity(opacity), Brand.lightBlue.opacity(0)],
                                 center: .center, startRadius: 0, endRadius: size / 2))
            .frame(width: size, height: size)
            .offset(x: x, y: y)
            .animation(.easeInOut(duration: 7).repeatForever(autoreverses: true), value: isDrifting)
            .allowsHitTesting(false)
    }
}
