import SwiftUI

/// Bagian atas panel: daftar gambar 1 jam terakhir, undo/redo hapus, dan waktu hapus otomatis.
struct SnapClipboardView: View {
    @ObservedObject var history: SnapHistory

    private static let maxListHeight: CGFloat = SnapRowView.height * 4

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            header
            if history.entries.isEmpty {
                emptyState
            } else {
                list
            }
            retentionRow
        }
        .padding(.horizontal, 10)
        .padding(.top, 10)
        .padding(.bottom, 6)
    }

    private var header: some View {
        HStack(spacing: 6) {
            Image(systemName: "photo.stack")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(Brand.blue)
                .accessibilityHidden(true)
            Text("Snap Clipboard")
                .font(.system(size: 13, weight: .semibold))
            if !history.entries.isEmpty {
                Text("\(history.entries.count)")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(Brand.blue)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 1)
                    .background(Capsule().fill(Brand.blue.opacity(0.14)))
                    .transition(.scale.combined(with: .opacity))
            }
            Spacer()
            toolButton("arrow.uturn.backward", label: "Undo delete", enabled: history.canUndo, key: "z", modifiers: .command) {
                withAnimation(Motion.spring) { history.undo() }
            }
            toolButton("arrow.uturn.forward", label: "Redo delete", enabled: history.canRedo, key: "z", modifiers: [.command, .shift]) {
                withAnimation(Motion.spring) { history.redo() }
            }
            toolButton("trash", label: "Delete all", enabled: !history.entries.isEmpty, key: nil, modifiers: []) {
                withAnimation(Motion.spring) { history.removeAllEntries() }
            }
        }
        .padding(.horizontal, 2)
    }

    private var list: some View {
        ScrollView(.vertical, showsIndicators: false) {
            LazyVStack(spacing: 4) {
                ForEach(history.entries) { entry in
                    SnapRowView(entry: entry, history: history)
                        .frame(height: SnapRowView.height - 4)
                        .transition(Motion.isReduced ? .opacity : .asymmetric(
                            insertion: .opacity.combined(with: .move(edge: .top)),
                            removal: .opacity.combined(with: .move(edge: .leading))))
                }
            }
        }
        .frame(height: min(CGFloat(history.entries.count) * SnapRowView.height, Self.maxListHeight))
        .animation(Motion.spring, value: history.entries)
    }

    private var emptyState: some View {
        VStack(spacing: 6) {
            Image(systemName: "photo.on.rectangle.angled")
                .font(.system(size: 22, weight: .light))
                .foregroundColor(Brand.blue.opacity(0.8))
                .accessibilityHidden(true)
            Text(history.retention == .off ? "Snap Clipboard is off" : "No snaps yet")
                .font(.system(size: 12, weight: .medium))
            Text(history.retention == .off
                 ? "Choose an auto-delete time to keep recent snaps."
                 : "Redacted screenshots show up here, ready to copy again.")
                .font(.system(size: 11))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
    }

    private var retentionRow: some View {
        HStack(spacing: 6) {
            Image(systemName: "clock.arrow.circlepath")
                .font(.system(size: 11))
                .foregroundColor(.secondary)
                .accessibilityHidden(true)
            Text("Auto-delete")
                .font(.system(size: 11))
                .foregroundColor(.secondary)
            Spacer()
            Menu {
                Picker("Auto-delete", selection: $history.retention) {
                    ForEach(SnapRetention.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                .pickerStyle(.inline)
            } label: {
                Text(history.retention.shortTitle)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(Brand.blue)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.visible)
            .fixedSize()
        }
        .padding(.horizontal, 2)
    }

    @ViewBuilder
    private func toolButton(_ symbol: String, label: String, enabled: Bool, key: KeyEquivalent?,
                            modifiers: EventModifiers, action: @escaping () -> Void) -> some View {
        let button = ToolButton(symbol: symbol, label: label, action: action).disabled(!enabled)
        if let key {
            button.keyboardShortcut(key, modifiers: modifiers)
        } else {
            button
        }
    }
}

private struct ToolButton: View {
    let symbol: String
    let label: String
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(isEnabled ? Brand.blue : .secondary.opacity(0.5))
                .frame(width: 26, height: 24)
                .background(RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(Brand.blue.opacity(isHovered && isEnabled ? 0.14 : 0)))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { inside in withAnimation(Motion.fade) { isHovered = inside } }
        .help(label)
        .accessibilityLabel(label)
    }
}
