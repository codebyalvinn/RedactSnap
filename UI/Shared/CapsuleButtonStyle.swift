import SwiftUI

/// Tombol kapsul: utama bergradasi, sekunder kaca. Membesar saat hover, mengecil saat ditekan.
struct CapsuleButtonStyle: ButtonStyle {
    var isPrimary = false

    func makeBody(configuration: Configuration) -> some View {
        Label(configuration: configuration, isPrimary: isPrimary)
    }

    private struct Label: View {
        let configuration: Configuration
        let isPrimary: Bool

        @Environment(\.isEnabled) private var isEnabled
        @State private var isHovered = false

        var body: some View {
            configuration.label
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(isPrimary ? .white : Brand.blue)
                .padding(.horizontal, 18)
                .padding(.vertical, 8)
                .background(background)
                .clipShape(Capsule())
                .overlay(Capsule().strokeBorder(isPrimary ? Color.clear : Brand.blue.opacity(0.35), lineWidth: 1))
                .opacity(isEnabled ? 1 : 0.45)
                .scaleEffect(scale)
                .animation(Motion.spring, value: scale)
                .onHover { isHovered = $0 }
        }

        private var scale: CGFloat {
            guard isEnabled, !Motion.isReduced else { return 1 }
            if configuration.isPressed { return 0.95 }
            return isHovered ? 1.04 : 1
        }

        @ViewBuilder
        private var background: some View {
            if isPrimary {
                Brand.fill.opacity(isHovered ? 0.88 : 1)
            } else {
                Brand.blue.opacity(isHovered ? 0.1 : 0)
            }
        }
    }
}
