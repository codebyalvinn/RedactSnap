import SwiftUI

/// Satu gambar di Snap Clipboard: klik menyalin ulang, tombol hapus muncul saat hover.
struct SnapRowView: View {
    static let height: CGFloat = 56

    let entry: SnapEntry
    @ObservedObject var history: SnapHistory

    @State private var thumbnail: CGImage?
    @State private var isHovered = false
    @State private var didCopy = false
    @State private var resetTask: Task<Void, Never>?

    var body: some View {
        HStack(spacing: 10) {
            thumbnailView
            VStack(alignment: .leading, spacing: 2) {
                Text(headline)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.primary)
                Text(didCopy ? "Copied to clipboard" : Self.age(of: entry.createdAt))
                    .font(.system(size: 11))
                    .foregroundColor(didCopy ? Brand.green : .secondary)
            }
            Spacer(minLength: 4)
            if didCopy {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(Brand.green)
                    .accessibilityHidden(true)
                    .transition(.scale.combined(with: .opacity))
            } else if isHovered {
                Image(systemName: "doc.on.doc")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                    .transition(.opacity)
            }
            if isHovered {
                Button { history.remove(entry.id) } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.secondary)
                        .frame(width: 26, height: 26)
                        .background(Circle().fill(Color.primary.opacity(0.08)))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Delete")
                .transition(.opacity)
            }
        }
        .padding(.horizontal, 8)
        .frame(height: Self.height - 4)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Brand.blue.opacity(isHovered ? 0.10 : 0))
        )
        .contentShape(Rectangle())
        .onTapGesture(perform: copy)
        .onHover { inside in withAnimation(Motion.fade) { isHovered = inside } }
        .task(id: entry.id) { thumbnail = await history.thumbnail(for: entry.id) }
        .onDisappear { thumbnail = nil; resetTask?.cancel() }
        .accessibilityElement(children: .combine)
        .accessibilityHint("Copies this image to the clipboard")
        .accessibilityAddTraits(.isButton)
    }

    private var thumbnailView: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 7, style: .continuous).fill(Color.primary.opacity(0.06))
            if let thumbnail {
                Image(decorative: thumbnail, scale: 1)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .transition(.opacity)
            }
        }
        .frame(width: 64, height: 44)
        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.5))
        .animation(Motion.fade, value: thumbnail != nil)
    }

    private var headline: String {
        entry.redactedCount == 0 ? "No sensitive data" : "\(entry.redactedCount) redacted"
    }

    private func copy() {
        guard history.copy(entry.id) else { return }
        withAnimation(Motion.spring) { didCopy = true }
        resetTask?.cancel()
        resetTask = Task {
            try? await Task.sleep(nanoseconds: 1_400_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(Motion.fade) { didCopy = false }
        }
    }

    static func age(of date: Date, now: Date = Date()) -> String {
        let seconds = Int(now.timeIntervalSince(date))
        if seconds < 60 { return "Just now" }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: now)
    }
}
