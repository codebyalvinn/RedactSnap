import SwiftUI

/// Latar Quick-HUD: kaca, atau warna solid bila Reduce Transparency aktif.
struct HUDBackground: View {
    let isWarning: Bool

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast

    private var isHighContrast: Bool { contrast == .increased || AccessibilityOverrides.increaseContrast }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: HUDLayout.cornerRadius, style: .circular)
        ZStack {
            if reduceTransparency || AccessibilityOverrides.reduceTransparency {
                shape.fill(Color(nsColor: .windowBackgroundColor))
            } else {
                VisualEffectView(material: .hudWindow, cornerRadius: HUDLayout.cornerRadius)
            }
            shape.strokeBorder(isWarning ? Brand.warning : Color.primary.opacity(isHighContrast ? 0.6 : 0.2),
                               lineWidth: isWarning ? 2 : isHighContrast ? 1 : 0.5)
        }
    }
}
