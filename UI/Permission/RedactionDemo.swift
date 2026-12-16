import SwiftUI

/// Demo mini di modal izin: garis pindai lewat dan teks "rahasia" berubah jadi blur.
struct RedactionDemo: View {
    @State private var isRedacted = false

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            bar(width: 130)
            HStack(spacing: 6) {
                bar(width: 34)
                secret
            }
            bar(width: 100)
        }
        .padding(14)
        .background(Color(nsColor: .textBackgroundColor).opacity(0.85),
                    in: RoundedRectangle(cornerRadius: Layout.cardCornerRadius, style: .continuous))
        .rotationEffect(.degrees(-2))
        .shadow(color: Brand.blue.opacity(0.18), radius: 14, y: 8)
        .accessibilityHidden(true)
        .onAppear {
            guard !Motion.isReduced else {
                isRedacted = true
                return
            }
            withAnimation(.easeInOut(duration: 1.1).delay(0.6).repeatForever(autoreverses: true)) {
                isRedacted = true
            }
        }
    }

    private func bar(width: CGFloat) -> some View {
        Capsule()
            .fill(Color.primary.opacity(0.18))
            .frame(width: width, height: 7)
    }

    private var secret: some View {
        Text(verbatim: "sk-live-4f9a2c")
            .font(.system(size: 11, weight: .semibold, design: .monospaced))
            .blur(radius: isRedacted ? 4 : 0)
            .padding(.horizontal, 4)
            .overlay(
                RoundedRectangle(cornerRadius: 4)
                    .strokeBorder(Brand.danger, lineWidth: 1.5)
                    .scaleEffect(isRedacted ? 1 : 1.25)
                    .opacity(isRedacted ? 1 : 0)
            )
    }
}
