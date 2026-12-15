import SwiftUI

/// Isi Quick-HUD: header status, pratinjau dengan kotak yang bisa diklik, dan petunjuk.
struct HUDContentView: View {
    static let maxPreviewSize = CGSize(width: 420, height: 280)

    @ObservedObject var model: HUDModel
    let onClose: () -> Void
    let onDragChanged: (Bool) -> Void

    @State private var isFlashing = false
    @State private var hovered: Int?

    var body: some View {
        VStack(spacing: Layout.itemSpacing) {
            header
            if let image = model.image {
                preview(of: image)
                if !model.regions.isEmpty {
                    Text("Click a box to blur/unblur · Drag to app")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(Layout.hudPadding)
        .frame(width: Self.maxPreviewSize.width + 2 * Layout.hudPadding)
        .background(HUDBackground(isWarning: model.status.isWarning))
        .onChange(of: model.copyCount) { _ in flash() }
    }

    private var header: some View {
        HStack(spacing: 6) {
            statusIcon
                .frame(width: 16, height: 16)
            Text(model.status.title)
                .font(.system(size: 12, weight: .semibold))
                .opacity(isFlashing ? 0.2 : 1)
            Spacer(minLength: Layout.itemSpacing)
            HUDCloseButton(action: onClose)
        }
        .frame(height: 28)
    }

    @ViewBuilder
    private var statusIcon: some View {
        if model.status == .preparing {
            ProgressView()
                .controlSize(.small)
        } else {
            Image(systemName: model.status.isWarning ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                .font(.system(size: 14))
                .foregroundColor(model.status.isWarning ? .orange : .green)
                .accessibilityHidden(true)
        }
    }

    private func preview(of image: CGImage) -> some View {
        // Aspect-fit dalam batas pratinjau, tanpa memperbesar gambar kecil.
        let width = CGFloat(image.width)
        let height = CGFloat(image.height)
        let factor = min(Self.maxPreviewSize.width / width, Self.maxPreviewSize.height / height, 1)
        return Image(decorative: image, scale: 1)
            .resizable()
            .frame(width: width * factor, height: height * factor)
            .overlay(RegionOverlayView(regions: model.regions, factor: factor,
                                       hovered: hovered, onToggle: model.toggle))
            .overlay(DragSourceView(
                onClick: { point in
                    if let index = RegionGeometry.index(at: point, in: model.regions, factor: factor) {
                        model.toggle(index)
                    }
                },
                onHover: { point in
                    hovered = point.flatMap { RegionGeometry.index(at: $0, in: model.regions, factor: factor) }
                },
                dragContent: { model.dragContent },
                onDragChanged: onDragChanged
            ))
            .clipShape(RoundedRectangle(cornerRadius: Layout.previewCornerRadius))
            .overlay(RoundedRectangle(cornerRadius: Layout.previewCornerRadius)
                .strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.5)
                .allowsHitTesting(false))
    }

    private func flash() {
        isFlashing = true
        withAnimation(.easeIn(duration: 0.35)) {
            isFlashing = false
        }
    }
}
