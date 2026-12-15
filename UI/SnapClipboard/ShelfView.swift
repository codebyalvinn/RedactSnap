import SwiftUI

/// Snap Shelf: deretan kartu horizontal di dalam jendela kaca, dengan tombol `menu ›`.
struct ShelfView: View {
    static let width: CGFloat = 540

    @ObservedObject var model: ShelfModel
    @ObservedObject var history: SnapHistory

    init(model: ShelfModel) {
        self.model = model
        history = model.history
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            header
            content
        }
        .padding(.top, 14)
        .padding(.bottom, 10)
        .frame(width: Self.width)
        .background(MenuPanelBackground())
        .onChange(of: history.entries) { _ in model.reconcileSelection() }
    }

    // MARK: Header

    private var header: some View {
        HStack(spacing: 8) {
            if model.showUndoToast {
                Text("Snap deleted ·")
                    .foregroundColor(.secondary)
                Button { withAnimation(Motion.spring) { model.undo() } } label: {
                    Text("Undo ⌘Z").foregroundColor(Brand.blue).fontWeight(.semibold)
                }
                .buttonStyle(.plain)
            } else {
                Text(model.headerTitle).foregroundColor(.secondary)
            }
            Spacer()
            MenuButton(model: model)
        }
        .font(.system(size: 12))
        .frame(height: 22)
        .padding(.horizontal, 16)
        .animation(Motion.fade, value: model.showUndoToast)
    }

    // MARK: Isi

    @ViewBuilder
    private var content: some View {
        if history.entries.isEmpty {
            empty
        } else {
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 14) {
                        ForEach(history.entries) { entry in
                            GeometryReader { proxy in
                                ShelfCardView(entry: entry, model: model,
                                              curve: ShelfCurve(cardMidX: proxy.frame(in: .named("shelfViewport")).midX,
                                                                viewportWidth: Self.width))
                            }
                            .frame(width: ShelfCardView.size.width, height: ShelfCardView.size.height)
                            .id(entry.id)
                                .transition(!model.animatesEntries ? .identity : Motion.isReduced ? .opacity
                                    : .asymmetric(insertion: .opacity.combined(with: .scale(scale: 0.92)),
                                                  removal: .opacity.combined(with: .scale(scale: 0.9))))
                        }
                    }
                    .padding(.horizontal, 16)
                }
                .frame(height: ShelfCardView.size.height + 16)
                .coordinateSpace(name: "shelfViewport")
                .animation(model.animatesEntries ? Motion.spring : nil, value: history.entries)
                .onChange(of: model.selectedID) { id in
                    guard let id else { return }
                    withAnimation(Motion.fade) { proxy.scrollTo(id, anchor: .center) }
                }
            }
        }
    }

    private var empty: some View {
        VStack(spacing: 6) {
            Image(systemName: history.retention == .off ? "tray" : "photo.on.rectangle.angled")
                .font(.system(size: 22, weight: .light))
                .foregroundColor(Brand.blue.opacity(0.8))
                .accessibilityHidden(true)
            Text(history.retention == .off ? "Snap history is off." : "No recent snaps. Press ⌘⇧X to redact an area.")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .frame(height: ShelfCardView.size.height + 16)
    }
}

/// Tombol `menu ›`: hover membuka flyout, klik mengunci.
private struct MenuButton: View {
    @ObservedObject var model: ShelfModel
    @State private var isHovered = false

    var body: some View {
        Button(action: model.onMenuClick) {
            HStack(spacing: 3) {
                Text("menu")
                Image(systemName: "chevron.right").font(.system(size: 10, weight: .semibold))
            }
            .font(.system(size: 12, weight: .medium))
            .foregroundColor(Brand.blue)
            .padding(.horizontal, 9)
            .frame(height: 22)
            .background(Capsule().fill(Brand.blue.opacity(isHovered || model.isFlyoutOpen ? 0.16 : 0.08)))
        }
        .buttonStyle(.plain)
        .onHover { inside in
            isHovered = inside
            model.onMenuHover(inside)
        }
        .accessibilityLabel("Menu")
    }
}
