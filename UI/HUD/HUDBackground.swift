import SwiftUI

/// Latar Quick-HUD: kaca, atau warna solid bila Reduce Transparency aktif.
struct HUDBackground: View {
    let isWarning: Bool

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Layout.hudCornerRadius, style: .circular)
        ZStack {
            if reduceTransparency || AccessibilityOverrides.reduceTransparency {
                shape.fill(Color(nsColor: .windowBackgroundColor))
            } else {
                VisualEffectView(material: .hudWindow, cornerRadius: Layout.hudCornerRadius)
            }
            shape.strokeBorder(isWarning ? Color.orange : Color.primary.opacity(0.2),
                               lineWidth: isWarning ? 2 : 0.5)
        }
    }
}
