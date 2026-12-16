import SwiftUI

struct LicenseView: View {
    @ObservedObject var model: LicenseModel
    let onBuy: (URL) -> Void
    let onDone: () -> Void

    var body: some View {
        VStack(spacing: Layout.sectionSpacing) {
            if model.isActivated {
                activated
            } else {
                form
            }
        }
        .padding([.horizontal, .bottom], Layout.windowPadding)
        .padding(.top, Layout.titleBarInset)
        .frame(width: 420)
        .background(GlassBackdrop())
        .animation(Motion.spring, value: model.isActivated)
        .animation(Motion.spring, value: model.errorMessage)
        .onChange(of: model.errorMessage) { if let message = $0 { Announcer.announce(message) } }
    }

    private var activated: some View {
        VStack(spacing: Layout.sectionSpacing) {
            HeroIcon(systemName: "checkmark.seal.fill", tint: Brand.green)
            VStack(spacing: Layout.itemSpacing) {
                Text("Licensed ✓")
                    .font(.system(size: 19, weight: .bold))
                    .tracking(-0.3)
                Text("Thank you. RedactSnap is unlocked on this Mac.")
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            Button("Done", action: onDone)
                .keyboardShortcut(.defaultAction)
                .buttonStyle(CapsuleButtonStyle(isPrimary: true))
        }
    }

    private var form: some View {
        VStack(spacing: Layout.sectionSpacing) {
            HeroIcon(systemName: "key.fill")
            VStack(spacing: Layout.itemSpacing) {
                Text("Enter License Key")
                    .font(.system(size: 19, weight: .bold))
                    .tracking(-0.3)
                Text(model.trialLine)
                    .foregroundColor(.secondary)
            }
            VStack(alignment: .leading, spacing: Layout.itemSpacing) {
                TextField("License key", text: $model.key)
                    .textFieldStyle(.roundedBorder)
                    .disableAutocorrection(true)
                    .accessibilityHint("Paste the key from your purchase email")
                if let message = model.errorMessage {
                    Label { Text(message) } icon: {
                        Image(systemName: "exclamationmark.circle.fill").foregroundColor(Brand.danger)
                    }
                        .font(.callout)
                        .fixedSize(horizontal: false, vertical: true)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            HStack(spacing: Layout.itemSpacing) {
                if let url = model.checkoutURL {
                    Button("Buy License…") { onBuy(url) }
                        .buttonStyle(CapsuleButtonStyle())
                }
                Spacer()
                if model.isActivating {
                    ProgressView()
                        .controlSize(.small)
                }
                Button("Activate") {
                    Task { await model.activate() }
                }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(CapsuleButtonStyle(isPrimary: true))
                .disabled(!model.canActivate)
            }
            Divider()
            HStack(alignment: .firstTextBaseline, spacing: Layout.itemSpacing) {
                Image(systemName: "lock.fill")
                    .accessibilityHidden(true)
                Text("Activating sends your key and this Mac’s name to our payment provider, Polar. Your screenshots never leave this Mac.")
                    .fixedSize(horizontal: false, vertical: true)
            }
            .font(.caption)
            .foregroundColor(.secondary)
        }
    }
}
