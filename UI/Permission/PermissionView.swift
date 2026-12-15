import SwiftUI

/// Isi modal izin Screen Recording (BLUEPRINT §2).
struct PermissionView: View {
    @ObservedObject var model: PermissionModel
    let onNotNow: () -> Void
    let onRestart: () -> Void

    var body: some View {
        VStack(spacing: Layout.sectionSpacing) {
            HeroIcon(systemName: "eye.slash.fill")

            VStack(spacing: Layout.itemSpacing) {
                Text("RedactSnap needs Screen Recording access")
                    .font(.title3.weight(.semibold))
                Text("To blur secrets, RedactSnap must see the area you select. Here's exactly what happens:")
                    .foregroundColor(.secondary)
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: 12) {
                bullet("viewfinder", "Only the area you drag is captured")
                bullet("desktopcomputer", "Text recognition runs on this Mac (Apple Vision). Nothing is uploaded, ever.")
                bullet("hand.raised.fill", "No account, no analytics, no tracking")
            }
            .padding(Layout.sectionSpacing)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.primary.opacity(0.05),
                        in: RoundedRectangle(cornerRadius: Layout.groupCornerRadius, style: .continuous))

            Text("macOS will ask you to restart RedactSnap after you turn it on. That's normal.")
                .font(.callout)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            buttons
                .controlSize(.large)
        }
        .padding([.horizontal, .bottom], Layout.windowPadding)
        .padding(.top, Layout.itemSpacing)
        .frame(width: 440)
    }

    private func bullet(_ symbol: String, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: symbol)
                .foregroundColor(.accentColor)
                .frame(width: 20)
                .accessibilityHidden(true)
            Text(text)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder
    private var buttons: some View {
        switch model.step {
        case .intro:
            HStack {
                Spacer()
                Button("Not Now", action: onNotNow)
                    .keyboardShortcut(.cancelAction)
                Button("Open System Settings", action: model.openSystemSettings)
                    .keyboardShortcut(.defaultAction)
            }
        case .waiting:
            HStack(spacing: Layout.itemSpacing) {
                ProgressView()
                    .controlSize(.small)
                Text("Waiting for permission…")
                Spacer()
                Button("Not Now", action: onNotNow)
                    .keyboardShortcut(.cancelAction)
            }
        case .restart:
            HStack {
                Spacer()
                Button("Restart RedactSnap", action: onRestart)
                    .keyboardShortcut(.defaultAction)
            }
        }
    }
}
