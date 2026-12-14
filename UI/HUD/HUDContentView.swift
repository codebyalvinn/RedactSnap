import SwiftUI

/// Isi Quick-HUD (versi statis; interaksi kotak menyusul di H3S2).
struct HUDContentView: View {
    static let maxPreviewSize = CGSize(width: 420, height: 280)

    let status: HUDStatus
    let image: CGImage?
    let onClose: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            header
            if let image {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .frame(width: previewSize(of: image).width, height: previewSize(of: image).height)
                    .cornerRadius(4)
            }
        }
        .padding(10)
        .frame(width: Self.maxPreviewSize.width + 20)
        .background(Color(nsColor: .windowBackgroundColor))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(status.isWarning ? Color.orange : Color.primary.opacity(0.15),
                              lineWidth: status.isWarning ? 2 : 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var header: some View {
        HStack(spacing: 6) {
            if status == .preparing {
                ProgressView()
                    .controlSize(.small)
            } else {
                Circle()
                    .fill(status.isWarning ? Color.orange : Color.green)
                    .frame(width: 8, height: 8)
            }
            Text(status.title)
                .font(.system(size: 12, weight: .semibold))
            Spacer(minLength: 8)
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .frame(width: 20, height: 20)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close")
        }
        .frame(height: 28)
    }

    /// Aspect-fit dalam batas pratinjau, tanpa memperbesar gambar kecil.
    private func previewSize(of image: CGImage) -> CGSize {
        let width = CGFloat(image.width)
        let height = CGFloat(image.height)
        let factor = min(Self.maxPreviewSize.width / width, Self.maxPreviewSize.height / height, 1)
        return CGSize(width: width * factor, height: height * factor)
    }
}
