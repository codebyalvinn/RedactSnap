import SwiftUI

/// Isi modal izin Screen Recording (BLUEPRINT §2).
struct PermissionView: View {
    @ObservedObject var model: PermissionModel
    let onNotNow: () -> Void
    let onRestart: () -> Void

    var body: some View {
        VStack(spacing: Layout.sectionSpacing) {
            RedactionDemo()
                .padding(.bottom, 4)

            VStack(spacing: Layout.itemSpacing) {
                Text("RedactSnap needs Screen Recording access")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                Text("To blur secrets, RedactSnap must see the area you select. Here's exactly what happens:")
                    .font(.system(size: 13, design: .rounded))
                    .foregroundColor(.secondary)
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)

            VStack(spacing: Layout.itemSpacing) {
                FeatureCard(symbol: "viewfinder", tint: .blue,
                            text: "Only the area you drag is captured", order: 0)
                FeatureCard(symbol: "desktopcomputer", tint: .purple,
                            text: "Text recognition runs on this Mac (Apple Vision). Nothing is uploaded, ever.", order: 1)
                FeatureCard(symbol: "hand.raised.fill", tint: .pink,
                            text: "No account, no analytics, no tracking", order: 2)
            }

            Text("macOS will ask you to restart RedactSnap after you turn it on. That's normal.")
                .font(.system(size: 12, design: .rounded))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            buttons
                .animation(Motion.spring, value: model.step)
        }
        .padding([.horizontal, .bottom], Layout.windowPadding)
        .padding(.top, Layout.titleBarInset)
        .frame(width: 420)
        .background(GlassBackdrop())
    }

    @ViewBuilder
    private var buttons: some View {
        switch model.step {
        case .intro:
            HStack {
                Button("Not Now", action: onNotNow)
                    .keyboardShortcut(.cancelAction)
                    .buttonStyle(CapsuleButtonStyle())
                Spacer()
                Button("Open System Settings", action: model.openSystemSettings)
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(CapsuleButtonStyle(isPrimary: true))
            }
            .transition(.opacity)
        case .waiting:
            HStack(spacing: Layout.itemSpacing) {
                ProgressView()
                    .controlSize(.small)
                Text("Waiting for permission…")
                    .font(.system(size: 13, design: .rounded))
                Spacer()
                Button("Not Now", action: onNotNow)
                    .keyboardShortcut(.cancelAction)
                    .buttonStyle(CapsuleButtonStyle())
            }
            .transition(.move(edge: .trailing).combined(with: .opacity))
        case .restart:
            Button("Restart RedactSnap", action: onRestart)
                .keyboardShortcut(.defaultAction)
                .buttonStyle(CapsuleButtonStyle(isPrimary: true))
                .transition(.scale.combined(with: .opacity))
        }
    }
}
