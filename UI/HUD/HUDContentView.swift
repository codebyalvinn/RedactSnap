import SwiftUI

/// Isi Quick-HUD: header status, pratinjau dengan kotak yang bisa diklik, dan petunjuk.
struct HUDContentView: View {
    @ObservedObject var model: HUDModel
    let availableHeight: CGFloat
    let onClose: () -> Void
    var onEdit: () -> Void = {}
    let onDrag: (DragPhase) -> Void

    @State private var isPopped = false
    @State private var hovered: Int?

    private var pixels: CGSize {
        model.image.map { CGSize(width: $0.width, height: $0.height) } ?? .zero
    }

    private var width: CGFloat {
        guard model.image != nil else { return HUDLayout.statusOnlyWidth }
        return HUDLayout.contentWidth(
            previewWidth: HUDLayout.previewSize(pixels: pixels, availableHeight: availableHeight, expanded: model.isExpanded, enlarged: true).width)
    }

    var body: some View {
        VStack(spacing: HUDLayout.spacing) {
            header
            if let image = model.image {
                preview(of: image)
                if !model.regions.isEmpty, model.isExpanded {
                    hint
                }
            }
        }
        .padding(HUDLayout.padding)
        .frame(width: width + 2 * HUDLayout.padding)
        .background(HUDBackground(isWarning: model.status.isWarning))
        .animation(Motion.isReduced ? nil : HUDPresenter.morph, value: model.isExpanded)
        .onChange(of: model.copyCount) { _ in pop() }
        // HUD tidak pernah mengambil fokus, jadi hasilnya diumumkan.
        .onAppear { Announcer.announce(model.status.title) }
        .onChange(of: model.status) { Announcer.announce($0.title) }
    }

    private var header: some View {
        HStack(spacing: 6) {
            statusIcon
                .frame(width: 16, height: 16)
                .scaleEffect(isPopped ? 1.4 : 1)
            Text(model.status.title)
                .font(.system(size: 12, weight: .semibold))
                .lineLimit(2)
                .minimumScaleFactor(0.85)
                .id(model.status.title)
                .transition(.opacity)
            Spacer(minLength: 0)
            HStack(spacing: 2) {
                if model.image != nil || model.canEdit {
                    HUDEditButton(isEnabled: model.canEdit, action: onEdit)
                }
                HUDCloseButton(action: onClose)
            }
        }
        .padding(.horizontal, 4)
        .frame(height: HUDLayout.headerHeight)
        .animation(Motion.fade, value: model.status)
    }

    /// Satu baris bila muat, dua baris di jendela sempit.
    private var hint: some View {
        ViewThatFits(in: .horizontal) {
            Text("Click a box to blur/unblur · Drag to app")
                .fixedSize()
            VStack(spacing: 0) {
                Text("Click a box to blur/unblur")
                Text("Drag to app")
            }
        }
        .font(.system(size: 10))
        .foregroundColor(.secondary)
        .padding(.vertical, 1)
    }

    @ViewBuilder
    private var statusIcon: some View {
        if model.status == .preparing {
            ProgressView()
                .controlSize(.small)
        } else {
            Image(systemName: model.status.isWarning ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                .font(.system(size: 14))
                .foregroundColor(model.status.isWarning ? Brand.warning : Brand.green)
                .accessibilityHidden(true)
        }
    }

    private func preview(of image: CGImage) -> some View {
        let factor = HUDLayout.factor(pixels: pixels, availableHeight: availableHeight, expanded: model.isExpanded, enlarged: true)
        let size = HUDLayout.previewSize(pixels: pixels, availableHeight: availableHeight, expanded: model.isExpanded, enlarged: true)
        return ZStack {
            // Ganti gambar dengan silang-pudar setiap clipboard ditulis ulang.
            Image(decorative: image, scale: 1)
                .resizable()
                .id(model.copyCount)
                .transition(.opacity)
        }
        .animation(Motion.fade, value: model.copyCount)
        .frame(width: size.width, height: size.height)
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
            onDrag: onDrag
        ))
        .clipShape(RoundedRectangle(cornerRadius: HUDLayout.previewCornerRadius))
        .overlay(RoundedRectangle(cornerRadius: HUDLayout.previewCornerRadius)
            .strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.5)
            .allowsHitTesting(false))
        // Selama gambar masih "terbang" menuju tempat ini.
        .opacity(model.isPreviewHidden ? 0 : 1)
    }

    /// Ikon centang "melompat" saat clipboard diperbarui.
    private func pop() {
        guard !Motion.isReduced else { return }
        isPopped = true
        withAnimation(Motion.spring) {
            isPopped = false
        }
    }
}
