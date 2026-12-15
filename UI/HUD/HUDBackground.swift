import SwiftUI

/// Latar Quick-HUD: kaca, atau warna solid bila Reduce Transparency aktif.
struct HUDBackground: View {
    let isWarning: Bool

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: HUDLayout.cornerRadius, style: .circular)
        ZStack {
            if reduceTransparency || AccessibilityOverrides.reduceTransparency {
                shape.fill(Color(nsColor: .windowBackgroundColor))
            } else {
                VisualEffectView(material: .hudWindow, cornerRadius: HUDLayout.cornerRadius)
            }
            shape.strokeBorder(isWarning ? Color.orange : Color.primary.opacity(0.2),
                               lineWidth: isWarning ? 2 : 0.5)
        }
    }
}
