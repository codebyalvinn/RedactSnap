import SwiftUI

/// Isi modal izin Screen Recording (BLUEPRINT §2).
struct PermissionView: View {
    @ObservedObject var model: PermissionModel
    let onNotNow: () -> Void
    let onRestart: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "eye.slash.fill")
                .font(.system(size: 40))
                .accessibilityHidden(true)

            Text("RedactSnap needs Screen Recording access")
                .font(.headline)

            VStack(alignment: .leading, spacing: 8) {
                Text("To blur secrets, RedactSnap must see the area you select. Here's exactly what happens:")
                bullet("Only the area you drag is captured")
                bullet("Text recognition runs on this Mac (Apple Vision). Nothing is uploaded, ever.")
                bullet("No account, no analytics, no tracking")
                Text("macOS will ask you to restart RedactSnap after you turn it on. That's normal.")
                    .foregroundColor(.secondary)
                    .padding(.top, 4)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)

            buttons
        }
        .padding(24)
        .frame(width: 420)
    }

    private func bullet(_ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: "checkmark")
            Text(text)
        }
    }

    @ViewBuilder
    private var buttons: some View {
        switch model.step {
        case .intro:
            HStack {
                Button("Not Now", action: onNotNow)
                    .keyboardShortcut(.cancelAction)
                Button("Open System Settings", action: model.openSystemSettings)
                    .keyboardShortcut(.defaultAction)
            }
        case .waiting:
            HStack(spacing: 8) {
                ProgressView()
                    .controlSize(.small)
                Text("Waiting for permission…")
                Spacer()
                Button("Not Now", action: onNotNow)
                    .keyboardShortcut(.cancelAction)
            }
        case .restart:
            Button("Restart RedactSnap", action: onRestart)
                .keyboardShortcut(.defaultAction)
        }
    }
}
