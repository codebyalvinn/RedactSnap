import SwiftUI

/// Satu kartu snap: thumbnail, label (jumlah redaksi · app · usia), aksi hover, dan sumber drag.
struct ShelfCardView: View {
    static let size = CGSize(width: 226, height: 150)

    let entry: SnapEntry
    @ObservedObject var model: ShelfModel

    @State private var card: SnapCard?
    @State private var isHovered = false

    private var isSelected: Bool { model.selectedID == entry.id }
    private var isCopied: Bool { model.copiedID == entry.id }
    private var isDragging: Bool { model.draggingID == entry.id }

    var body: some View {
        ZStack {
            Color.white
            if let card {
                Image(decorative: card.thumbnail, scale: 1)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: Self.size.width, height: Self.size.height)
                    .clipped()
                    .transition(.opacity)
            }
            DragSourceView(
                onClick: { _ in model.copy(entry.id) },
                onHover: { _ in },
                dragContent: dragContent,
                onDrag: { phase in model.onCardDrag(entry.id, phase) },
                onBegan: { frame in model.onCardDragBegan(entry.id, frame) }
            )
            VStack {
                if isHovered && !isDragging {
                    HStack(spacing: 6) {
                        Spacer()
                        cardButton("doc.on.doc", label: "Copy") { model.copy(entry.id) }
                        cardButton("trash", label: "Delete") { withAnimation(Motion.spring) { model.delete(entry.id) } }
                    }
                    .transition(.opacity)
                }
                Spacer()
                label
            }
            .padding(8)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
            .strokeBorder(isSelected ? Brand.blue : Color.primary.opacity(0.14), lineWidth: isSelected ? 2 : 1)
            .allowsHitTesting(false))
        .offset(y: isHovered && !Motion.isReduced ? -2 : 0)
        .opacity(isDragging ? 0.4 : 1)
        .animation(Motion.spring, value: isHovered)
        .animation(Motion.fade, value: isSelected)
        .onHover { inside in withAnimation(Motion.fade) { isHovered = inside } }
        .task(id: entry.id) { card = await model.history.card(for: entry.id) }
        .onDisappear { card = nil }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
        .accessibilityHint("Copies this image to the clipboard")
        .accessibilityAddTraits(.isButton)
    }

    private var accessibilityText: String {
        "\(headline), \(card?.sourceApp ?? "Unknown"), \(Self.age(of: entry.createdAt))"
    }

    private var headline: String {
        entry.redactedCount == 0 ? "Clean" : "\(entry.redactedCount) redacted"
    }

    /// Kapsul semi-opaque agar terbaca di atas gambar apa pun.
    private var label: some View {
        HStack(spacing: 5) {
            Circle().fill(dotColor).frame(width: 7, height: 7)
            Text(isCopied ? "Copied ✓" : "\(headline) · \(card?.sourceApp ?? "Unknown") · \(Self.age(of: entry.createdAt))")
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.white)
                .lineLimit(1)
                .truncationMode(.tail)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(Capsule().fill(Color.black.opacity(0.62)))
        .frame(maxWidth: .infinity, alignment: .leading)
        .allowsHitTesting(false)
    }

    private var dotColor: Color {
        if isCopied { return Brand.green }
        return entry.redactedCount == 0 ? Color.gray : Color(nsColor: .systemRed)
    }

    private func cardButton(_ symbol: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.white)
                .frame(width: 26, height: 26)
                .background(Circle().fill(Color.black.opacity(0.62)))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private func dragContent() -> (png: Data, preview: CGImage)? {
        guard let card, let png = model.history.pngData(for: entry.id) else { return nil }
        return (png, card.thumbnail)
    }

    static func age(of date: Date, now: Date = Date()) -> String {
        let seconds = Int(now.timeIntervalSince(date))
        if seconds < 60 { return "Just now" }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: now)
    }
}
