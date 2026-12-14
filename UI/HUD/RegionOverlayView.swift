import SwiftUI

/// Kotak klik di atas pratinjau. Merah = diblur, putus-putus abu = terbuka.
struct RegionOverlayView: View {
    let regions: [DetectedRegion]
    /// Piksel gambar → pt pratinjau.
    let factor: CGFloat
    let onToggle: (Int) -> Void

    @State private var hovered: Int?

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.clear
            ForEach(RegionGeometry.drawingOrder(of: regions), id: \.self) { index in
                box(index)
            }
        }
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
        .onHover { inside in
            if inside {
                hovered = index
            } else if hovered == index {
                hovered = nil
            }
        }
        .accessibilityLabel(region.isRedacted ? "Unblur" : "Blur")
        .help(region.isRedacted ? "Click to unblur" : "Click to blur")
        .position(x: hit.midX, y: hit.midY)
    }

    @ViewBuilder
    private func outline(_ region: DetectedRegion, isHovered: Bool) -> some View {
        if region.isRedacted {
            Rectangle().strokeBorder(Color.red, lineWidth: 1.5)
        } else if region.category != nil || isHovered {
            Rectangle().strokeBorder(Color.gray, style: StrokeStyle(lineWidth: 1, dash: [3, 2]))
        }
    }
}
