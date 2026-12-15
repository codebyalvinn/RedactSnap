import SwiftUI

/// Baris yang bisa dipilih di flyout, urut atas ke bawah. Dipakai view dan navigasi keyboard.
enum FlyoutItem: Equatable {
    case redact, recall, buy, enterLicense, login, clearHistory, guide, about, quit
}

extension ShelfModel {
    /// Baris yang aktif saat ini (urutan = urutan tampil, tanpa baris status dan menu Auto-delete).
    var flyoutItems: [FlyoutItem] {
        var items: [FlyoutItem] = [.redact, .recall]
        if !isLicensed {
            if canBuy { items.append(.buy) }
            items.append(.enterLicense)
        }
        items += [.login, .clearHistory, .guide, .about, .quit]
        return items
    }

    func moveFlyoutSelection(_ delta: Int) {
        let count = flyoutItems.count
        guard count > 0 else { return }
        guard let current = flyoutSelection else {
            flyoutSelection = delta > 0 ? 0 : count - 1
            return
        }
        flyoutSelection = (current + delta + count) % count
    }
}

/// Flyout `menu ›`: aksi, lisensi, Auto-delete, Open at Login, Guide, About, Quit.
struct FlyoutView: View {
    static let width: CGFloat = 248

    @ObservedObject var model: ShelfModel
    @ObservedObject var history: SnapHistory

    init(model: ShelfModel) {
        self.model = model
        history = model.history
    }

    private func isSelected(_ item: FlyoutItem) -> Bool {
        guard let index = model.flyoutSelection else { return false }
        return model.flyoutItems.indices.contains(index) && model.flyoutItems[index] == item
    }

    var body: some View {
        VStack(spacing: 1) {
            MenuRow(symbol: "viewfinder", title: "Redact Area", isHighlighted: isSelected(.redact),
                    action: model.actions.redactArea) { key(model.isHotKeyAvailable ? "⌘⇧X" : "unavailable") }
            MenuRow(symbol: "clock.arrow.circlepath", title: "Open Recall HUD", isHighlighted: isSelected(.recall),
                    action: model.actions.recall) { key(model.isRecallAvailable ? "⌥⌘X" : "unavailable") }
            divider
            if !model.isLicensed {
                MenuRow(symbol: "hourglass", title: model.licenseTitle, isDisabled: true) {
                    if model.canBuy {
                        Button(action: model.actions.buy) {
                            Text("Buy").font(.system(size: 11, weight: .semibold)).foregroundColor(.white)
                                .padding(.horizontal, 10).padding(.vertical, 2)
                                .background(Capsule().fill(Brand.blue.opacity(isSelected(.buy) ? 0.8 : 1)))
                        }
                        .buttonStyle(.plain)
                    }
                }
                MenuRow(symbol: "key", title: "Enter License Key…", isHighlighted: isSelected(.enterLicense),
                        action: model.actions.enterLicense)
            }
            retentionRow
            MenuRow(symbol: "power.circle", title: "Open at Login", isHighlighted: isSelected(.login),
                    action: { model.setOpensAtLogin(!model.opensAtLogin) }) {
                Toggle("", isOn: Binding(get: { model.opensAtLogin }, set: { model.setOpensAtLogin($0) }))
                    .toggleStyle(.switch).controlSize(.mini).labelsHidden()
                    .accessibilityLabel("Open at Login")
            }
            if let error = model.loginError {
                Text(error).font(.system(size: 10)).foregroundColor(.orange)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 12)
            }
            MenuRow(symbol: "trash", title: "Clear History…", isHighlighted: isSelected(.clearHistory),
                    isDisabled: history.entries.isEmpty, action: { withAnimation(Motion.spring) { model.clearHistory() } })
            divider
            MenuRow(symbol: "book", title: "Guide", isHighlighted: model.isGuideOpen || isSelected(.guide),
                    action: model.onGuideClick) {
                Image(systemName: "chevron.right").font(.system(size: 11, weight: .semibold)).foregroundColor(.secondary)
            }
            .onHover(perform: model.onGuideHover)
            MenuRow(symbol: "info.circle", title: "About RedactSnap", isHighlighted: isSelected(.about),
                    action: model.actions.showAbout)
            MenuRow(symbol: "xmark.circle", title: "Quit", isHighlighted: isSelected(.quit), action: model.actions.quit) {
                key("⌘Q")
            }
        }
        .padding(6)
        .frame(width: Self.width)
        .background(MenuPanelBackground())
        .onHover(perform: model.onFlyoutHover)
    }

    private var divider: some View {
        Divider().opacity(0.5).padding(.horizontal, 8).padding(.vertical, 3)
    }

    private func key(_ text: String) -> some View {
        Text(text).font(.system(size: 11)).foregroundColor(.secondary)
    }

    private var retentionRow: some View {
        HStack(spacing: 10) {
            Image(systemName: "timer").font(.system(size: 13, weight: .medium)).foregroundColor(Brand.blue)
                .frame(width: 18).accessibilityHidden(true)
            Text("Auto-delete").font(.system(size: 13))
            Spacer(minLength: 8)
            Menu {
                Picker("Auto-delete", selection: $history.retention) {
                    ForEach(SnapRetention.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.inline)
            } label: {
                Text(history.retention.shortTitle).font(.system(size: 12, weight: .semibold)).foregroundColor(Brand.blue)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.visible)
            .fixedSize()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
    }
}
