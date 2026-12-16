import SwiftUI

/// Kaca untuk panel menu bar dan jendela panduan: material, putih lembut, semburat biru muda.
struct MenuPanelBackground: View {
    static let cornerRadius: CGFloat = 16

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast

    private var isHighContrast: Bool { contrast == .increased || AccessibilityOverrides.increaseContrast }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous)
        ZStack {
            if reduceTransparency || AccessibilityOverrides.reduceTransparency {
                shape.fill(Color(nsColor: .windowBackgroundColor))
            } else {
                VisualEffectView(material: .popover, cornerRadius: Self.cornerRadius)
                Brand.paper
                Circle()
                    .fill(RadialGradient(colors: [Brand.lightBlue.opacity(0.5), Brand.lightBlue.opacity(0)],
                                         center: .center, startRadius: 0, endRadius: 130))
                    .frame(width: 260, height: 260)
                    .offset(x: -90, y: -120)
                    .allowsHitTesting(false)
            }
            shape.strokeBorder(Color.primary.opacity(isHighContrast ? 0.6 : 0.15), lineWidth: isHighContrast ? 1 : 0.5)
        }
        .clipShape(shape)
    }
}
