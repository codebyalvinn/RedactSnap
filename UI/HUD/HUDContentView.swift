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
        VStack(spacing: 8) {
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
        .padding(10)
        .frame(width: Self.maxPreviewSize.width + 20)
        .background(Color(nsColor: .windowBackgroundColor))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(model.status.isWarning ? Color.orange : Color.primary.opacity(0.15),
                              lineWidth: model.status.isWarning ? 2 : 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .onChange(of: model.copyCount) { _ in flash() }
    }

    private var header: some View {
        HStack(spacing: 6) {
            if model.status == .preparing {
                ProgressView()
                    .controlSize(.small)
            } else {
                Circle()
                    .fill(model.status.isWarning ? Color.orange : Color.green)
                    .frame(width: 8, height: 8)
            }
            Text(model.status.title)
                .font(.system(size: 12, weight: .semibold))
                .opacity(isFlashing ? 0.2 : 1)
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
            .cornerRadius(4)
    }

    private func flash() {
        isFlashing = true
        withAnimation(.easeIn(duration: 0.35)) {
            isFlashing = false
        }
    }
}
