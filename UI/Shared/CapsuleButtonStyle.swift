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
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundColor(isPrimary ? .white : .primary)
                .padding(.horizontal, 18)
                .padding(.vertical, 8)
                .background(background)
                .clipShape(Capsule())
                .overlay(Capsule().strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.5))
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
                LinearGradient(colors: [.purple, .blue], startPoint: .leading, endPoint: .trailing)
            } else {
                Color.primary.opacity(isHovered ? 0.14 : 0.08)
            }
        }
    }
}
