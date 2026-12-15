import SwiftUI

/// Outline kotak di atas pratinjau (mouse ditangani `DragSourceView`; tombol untuk VoiceOver). Merah = diblur, putus-putus abu = terbuka.
struct RegionOverlayView: View {
    let regions: [DetectedRegion]
    /// Piksel gambar → pt pratinjau.
    let factor: CGFloat
    let hovered: Int?
    let onToggle: (Int) -> Void

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.clear
            ForEach(RegionGeometry.drawingOrder(of: regions), id: \.self) { index in
                box(index)
            }
        }
        .animation(Motion.spring, value: hovered)
        .animation(Motion.fade, value: regions.map(\.isRedacted))
    }

    private func box(_ index: Int) -> some View {
        let region = regions[index]
        let visual = RegionGeometry.viewRect(for: region.rect, factor: factor)
        let hit = RegionGeometry.hitRect(for: visual)
        return Button {
            onToggle(index)
        } label: {
            ZStack {
                Color.clear
                outline(region, isHovered: hovered == index)
                    .frame(width: visual.width, height: visual.height)
            }
            .frame(width: hit.width, height: hit.height)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(region.isRedacted ? "Unblur" : "Blur")
        .position(x: hit.midX, y: hit.midY)
    }

    @ViewBuilder
    private func outline(_ region: DetectedRegion, isHovered: Bool) -> some View {
        let shape = RoundedRectangle(cornerRadius: 3)
        if region.isRedacted {
            shape.fill(Color.red.opacity(isHovered ? 0.18 : 0))
                .overlay(shape.strokeBorder(Color.red, lineWidth: isHovered ? 2 : 1.5))
        } else if region.category != nil || isHovered {
            shape.fill(Color.accentColor.opacity(isHovered ? 0.16 : 0))
                .overlay(shape.strokeBorder(Color.gray, style: StrokeStyle(lineWidth: isHovered ? 1.5 : 1, dash: [3, 2])))
        }
    }
}
