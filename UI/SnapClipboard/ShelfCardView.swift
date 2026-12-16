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

    /// Dihitung ShelfView dari posisi kartu di jendela.
    var curve = ShelfCurve(cardMidX: 270, viewportWidth: 540)

    var body: some View {
        ZStack {
            curved
                .rotation3DEffect(.degrees(Double(Motion.isReduced ? 0 : curve.angle)), axis: (x: 0, y: 1, z: 0),
                                  anchor: curve.anchor, perspective: 0.3)
                .scaleEffect(Motion.isReduced ? 1 : curve.scale)
                .opacity(Motion.isReduced ? 1 : Double(curve.opacity))
                // Gambar yang lebih lebar dari kartu meluap ke tetangganya; `clipped()` hanya memotong gambar,
                // bukan hit-test. Tanpa ini kartu di sebelahnya merebut hover dan klik dari kartu ini.
                .allowsHitTesting(false)
            // Lapisan mouse tidak ikut terdistorsi (NSView), jadi hanya aktif bila kartu cukup tegak.
            DragSourceView(
                onClick: { _ in if curve.isInteractive { model.copy(entry.id) } },
                onHover: { _ in },
                dragContent: { curve.isInteractive ? dragContent() : nil },
                onDrag: { phase in model.onCardDrag(entry.id, phase) },
                onBegan: { frame in model.onCardDragBegan(entry.id, frame) }
            )
            VStack {
                if isHovered && !isDragging && curve.isInteractive {
                    HStack(spacing: 6) {
                        Spacer()
                        cardButton("pencil", label: canEdit ? "Edit (E)" : EditorLimits.tooLargeTooltip, enabled: canEdit) { model.edit(entry.id) }
                        cardButton("doc.on.doc", label: "Copy") { model.copy(entry.id) }
                        cardButton("trash", label: "Delete") { withAnimation(Motion.spring) { model.delete(entry.id) } }
                    }
                    .transition(.opacity)
                }
                Spacer()
            }
            .padding(8)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .contentShape(Rectangle())
        .offset(y: isHovered && !Motion.isReduced && curve.isInteractive ? -2 : 0)
        .opacity(isDragging ? 0.4 : 1)
        .animation(Motion.spring, value: isHovered)
        .animation(Motion.fade, value: isSelected)
        .onHover { inside in
            if inside, curve.isInteractive, !isDragging { Haptics.tick() }
            withAnimation(Motion.fade) { isHovered = inside }
        }
        .task(id: entry.id) { card = await model.history.card(for: entry.id) }
        .onDisappear { card = nil }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
        .accessibilityHint("Copies this image to the clipboard")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        // Tombol hover tidak terlihat oleh VoiceOver: aksinya dipasang di kartu.
        .accessibilityAction { model.copy(entry.id) }
        .accessibilityAction(named: "Edit") { if canEdit { model.edit(entry.id) } }
        .accessibilityAction(named: "Delete") { model.delete(entry.id) }
    }

    /// Kabur progresif: salinan kabur di atas kartu, makin kuat ke sisi luar (tajam di sisi dalam),
    /// sehingga kartu tampak melengkung menjauh dari penonton seperti layar gulir.
    @ViewBuilder
    private var curved: some View {
        if Motion.isReduced || curve.blur < 0.2 {
            visual
        } else {
            let outer: UnitPoint = curve.outerIsLeading ? .leading : .trailing
            let inner: UnitPoint = curve.outerIsLeading ? .trailing : .leading
            // Sisi dalam tetap tajam, sisi luar berganti ke salinan kabur (crossfade lewat dua mask komplementer).
            ZStack {
                visual.mask(blendMask(from: inner, to: outer, sharp: true))
                visual.blur(radius: curve.blur, opaque: false)
                    .mask(blendMask(from: inner, to: outer, sharp: false).padding(-30))
                    .allowsHitTesting(false)
            }
        }
    }

    private func blendMask(from inner: UnitPoint, to outer: UnitPoint, sharp: Bool) -> some View {
        LinearGradient(stops: [.init(color: sharp ? .black : .clear, location: 0.1),
                               .init(color: sharp ? .clear : .black, location: 0.85)],
                       startPoint: inner, endPoint: outer)
    }

    /// Foto, label, dan bingkai kaca. Bagian inilah yang dilengkungkan.
    private var visual: some View {
        let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
        return ZStack {
            Color.white
            if let card {
                Image(decorative: card.thumbnail, scale: 1)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: Self.size.width, height: Self.size.height)
                    .clipped()
                    .transition(.opacity)
            }
            // Kilap kaca di sudut kiri atas.
            shape.fill(LinearGradient(colors: [.white.opacity(isSelected ? 0.30 : 0.14), .clear],
                                      startPoint: .topLeading, endPoint: UnitPoint(x: 0.6, y: 0.6)))
                .allowsHitTesting(false)
            VStack {
                Spacer()
                label
            }
            .padding(8)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .clipShape(shape)
        .overlay(shape.strokeBorder(Color.white.opacity(isSelected ? 0.7 : 0.35), lineWidth: 1).allowsHitTesting(false))
        .overlay(glassFrame)
        .shadow(color: Brand.blue.opacity(isSelected ? 0.30 : 0), radius: 10, y: 2)
    }

    /// Bingkai kaca semi-transparan di sekeliling kartu terpilih, menggantikan garis biru solid.
    @ViewBuilder
    private var glassFrame: some View {
        if isSelected {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(LinearGradient(colors: [.white.opacity(0.65), Brand.blue.opacity(0.28), .white.opacity(0.22)],
                                             startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 3.5)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.white.opacity(0.06)))
                .padding(-5)
                .allowsHitTesting(false)
                .transition(.opacity)
        }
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
        return entry.redactedCount == 0 ? Brand.neutral : Brand.danger
    }

    /// Gambar terlalu besar untuk editor: tombol Edit nonaktif dengan tooltip.
    private var canEdit: Bool { card.map { EditorLimits.canEdit($0.pixelSize) } ?? true }

    private func cardButton(_ symbol: String, label: String, enabled: Bool = true, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.white)
                .frame(width: 26, height: 26)
                .background(Circle().fill(Color.black.opacity(0.62)))
        }
        .buttonStyle(.plain)
        .onHover { inside in if inside, enabled { Haptics.tick() } }
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.45)
        .help(label)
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
