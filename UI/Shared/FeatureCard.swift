import SwiftUI

/// Satu poin janji privasi: ikon berwarna dan teks, muncul bergiliran.
struct FeatureCard: View {
    let symbol: String
    let text: String
    let order: Int

    @State private var hasAppeared = false
    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(Brand.blue)
                .frame(width: 30, height: 30)
                .background(Brand.blue.opacity(0.13), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                .scaleEffect(isHovered && !Motion.isReduced ? 1.1 : 1)
                .accessibilityHidden(true)
            Text(text)
                .font(.system(size: 13))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(10)
        .background(Color.primary.opacity(isHovered ? 0.06 : 0.035),
                    in: RoundedRectangle(cornerRadius: Layout.cardCornerRadius, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Layout.cardCornerRadius, style: .continuous)
            .strokeBorder(Color.primary.opacity(0.07), lineWidth: 0.5))
        .opacity(hasAppeared ? 1 : 0)
        .offset(y: hasAppeared || Motion.isReduced ? 0 : 14)
        .onHover { inside in withAnimation(Motion.spring) { isHovered = inside } }
        .onAppear {
            withAnimation((Motion.spring ?? Motion.fade).delay(Motion.duration(0.15 + 0.09 * Double(order)))) {
                hasAppeared = true
            }
        }
    }
}
