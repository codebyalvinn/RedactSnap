import SwiftUI

/// Recall HUD: pratinjau satu snap dengan ‹ ›, Copy, Delete, dan drag-out. Tanpa kotak toggle.
struct RecallView: View {
    @ObservedObject var model: RecallModel
    let availableHeight: CGFloat
    let onClose: () -> Void
    var onEdit: () -> Void = {}
    let onDrag: (DragPhase) -> Void

    @State private var isPopped = false

    var body: some View {
        Group {
            if model.isEmpty { emptyBody } else { body(for: model) }
        }
        .background(HUDBackground(isWarning: false))
    }

    private var emptyBody: some View {
        HStack(spacing: 8) {
            Image(systemName: "photo.on.rectangle.angled").foregroundColor(Brand.blue).accessibilityHidden(true)
            Text("No recent snaps · ⌘⇧X to redact").font(.system(size: 12, weight: .medium))
        }
        .padding(.horizontal, 16)
        .frame(width: HUDLayout.statusOnlyWidth, height: 46)
    }

    private var pixels: CGSize {
        model.image.map { CGSize(width: $0.width, height: $0.height) } ?? CGSize(width: 420, height: 280)
    }

    private func body(for model: RecallModel) -> some View {
        let size = HUDLayout.previewSize(pixels: pixels, availableHeight: availableHeight)
        let width = HUDLayout.contentWidth(previewWidth: size.width)
        return VStack(spacing: HUDLayout.spacing) {
            header
            ZStack {
                RoundedRectangle(cornerRadius: HUDLayout.previewCornerRadius).fill(Color.white)
                if let image = model.image {
                    Image(decorative: image, scale: 1).resizable()
                        .id(model.currentID)
                        .transition(.opacity)
                }
                DragSourceView(onClick: { _ in }, onHover: { _ in },
                               dragContent: dragContent, onDrag: onDrag)
                HStack {
                    arrow("chevron.left", label: "Previous snap", enabled: model.index > 0) { model.move(.previous) }
                    Spacer()
                    arrow("chevron.right", label: "Next snap", enabled: model.index < model.ids.count - 1) { model.move(.next) }
                }
                .padding(6)
            }
            .frame(width: size.width, height: size.height)
            .clipShape(RoundedRectangle(cornerRadius: HUDLayout.previewCornerRadius))
            .overlay(RoundedRectangle(cornerRadius: HUDLayout.previewCornerRadius)
                .strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.5).allowsHitTesting(false))
            .animation(Motion.fade, value: model.currentID)
            actions
        }
        .padding(HUDLayout.padding)
        .frame(width: width + 2 * HUDLayout.padding)
        .onChange(of: model.copyCount) { _ in pop() }
    }

    private var header: some View {
        HStack(spacing: 6) {
            Image(systemName: "checkmark.circle.fill").font(.system(size: 14))
                .foregroundColor(Brand.green).scaleEffect(isPopped ? 1.4 : 1).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                Text(headline).font(.system(size: 12, weight: .semibold))
                Text(detail).font(.system(size: 10)).foregroundColor(.secondary).lineLimit(1)
            }
            Spacer(minLength: 4)
            Text(model.positionText).font(.system(size: 11, weight: .medium)).foregroundColor(.secondary)
            HUDCloseButton(action: onClose)
        }
        .padding(.horizontal, 4)
        .frame(height: HUDLayout.headerHeight + 6)
    }

    private var headline: String {
        guard let entry = model.entry else { return "" }
        return entry.redactedCount == 0 ? "Clean" : "\(entry.redactedCount) redacted"
    }

    private var detail: String {
        guard let entry = model.entry else { return "" }
        var parts = [model.card?.sourceApp ?? "Unknown"]
        if let size = model.card?.pixelSize { parts.append("\(Int(size.width))×\(Int(size.height))") }
        parts.append(ShelfCardView.age(of: entry.createdAt))
        return parts.joined(separator: " · ")
    }

    /// Satu baris: judul + tombol bila muat, judul saja, atau ikon di jendela sempit (snap potret atau kecil).
    private var actions: some View {
        ViewThatFits(in: .horizontal) {
            actionRow(showsKeys: true).labelStyle(.titleAndIcon)
            actionRow(showsKeys: false).labelStyle(.titleAndIcon)
            actionRow(showsKeys: false).labelStyle(.iconOnly)
        }
        .padding(.top, 2)
        .padding(.bottom, 2)
    }

    private func actionRow(showsKeys: Bool) -> some View {
        HStack(spacing: 8) {
            Button { model.copy() } label: { Label(showsKeys ? "Copy ↩" : "Copy", systemImage: "doc.on.doc") }
                .buttonStyle(CapsuleButtonStyle(isPrimary: true))
                .accessibilityLabel("Copy, Return")
                .help("Copy (↩)")
            Button(action: onEdit) { Label(showsKeys ? "Edit E" : "Edit", systemImage: "pencil") }
                .buttonStyle(CapsuleButtonStyle())
                .disabled(!canEdit)
                .accessibilityLabel("Edit, E")
                .help(canEdit ? "Edit (E)" : EditorLimits.tooLargeTooltip)
            Button { withAnimation(Motion.spring) { model.delete() } } label: { Label(showsKeys ? "Delete ⌫" : "Delete", systemImage: "trash") }
                .buttonStyle(CapsuleButtonStyle())
                .accessibilityLabel("Delete this snap")
                .help("Delete (⌫)")
        }
        .lineLimit(1)
        .fixedSize()
    }

    private func arrow(_ symbol: String, label: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 12, weight: .bold)).foregroundColor(.white)
                .frame(width: 28, height: 28).background(Circle().fill(Color.black.opacity(0.55)))
        }
        .buttonStyle(.plain)
        .opacity(enabled ? 1 : 0)
        .disabled(!enabled)
        .accessibilityLabel(label)
    }

    private var canEdit: Bool { model.card.map { EditorLimits.canEdit($0.pixelSize) } ?? true }

    private func dragContent() -> (png: Data, preview: CGImage)? {
        guard let id = model.currentID, let image = model.image, let png = model.history.pngData(for: id) else { return nil }
        return (png, image)
    }

    private func pop() {
        guard !Motion.isReduced else { return }
        isPopped = true
        withAnimation(Motion.spring) { isPopped = false }
    }
}
