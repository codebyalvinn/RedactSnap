import SwiftUI

/// Outline kotak di atas pratinjau (mouse ditangani `DragSourceView`; tombol untuk VoiceOver). Merah = diblur, putus-putus abu = terbuka.
/// Semua kotak digambar dalam dua jalur; hanya kotak yang di-hover punya view sendiri. Satu tombol SwiftUI
/// per kotak menahan ±6 MB setelah halaman dengan ratusan baris teks (docs/PERF-H6.md).
struct RegionOverlayView: View {
    let regions: [DetectedRegion]
    /// Piksel gambar → pt pratinjau.
    let factor: CGFloat
    let hovered: Int?
    let onToggle: (Int) -> Void

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.clear
            RegionOutlines(rects: rects { $0.isRedacted }, lineWidth: 1.5)
                .stroke(Color.red, lineWidth: 1.5)
            RegionOutlines(rects: rects { !$0.isRedacted && $0.category != nil }, lineWidth: 1)
                .stroke(Color.gray, style: StrokeStyle(lineWidth: 1, dash: [3, 2]))
            if let hovered, regions.indices.contains(hovered) {
                let rect = viewRect(hovered)
                highlight(regions[hovered])
                    .frame(width: rect.width, height: rect.height)
                    .position(x: rect.midX, y: rect.midY)
                    .id(hovered)
                    .transition(.opacity)
            }
        }
        .animation(Motion.spring, value: hovered)
        .animation(Motion.fade, value: regions.map(\.isRedacted))
        .accessibilityChildren {
            ZStack(alignment: .topLeading) {
                ForEach(RegionGeometry.drawingOrder(of: regions), id: \.self) { index in
                    let hit = RegionGeometry.hitRect(for: viewRect(index))
                    Button(regions[index].isRedacted ? "Unblur" : "Blur") { onToggle(index) }
                        .frame(width: hit.width, height: hit.height)
                        .position(x: hit.midX, y: hit.midY)
                }
            }
        }
    }

    private func viewRect(_ index: Int) -> CGRect {
        RegionGeometry.viewRect(for: regions[index].rect, factor: factor)
    }

    private func rects(where isIncluded: (DetectedRegion) -> Bool) -> [CGRect] {
        regions.indices.filter { $0 != hovered && isIncluded(regions[$0]) }.map(viewRect)
    }

    @ViewBuilder
    private func highlight(_ region: DetectedRegion) -> some View {
        let shape = RoundedRectangle(cornerRadius: 3)
        if region.isRedacted {
            shape.fill(Color.red.opacity(0.18))
                .overlay(shape.strokeBorder(Color.red, lineWidth: 2))
        } else {
            shape.fill(Brand.blue.opacity(0.16))
                .overlay(shape.strokeBorder(Color.gray, style: StrokeStyle(lineWidth: 1.5, dash: [3, 2])))
        }
    }
}
