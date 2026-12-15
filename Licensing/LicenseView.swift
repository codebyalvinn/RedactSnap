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
        .padding(.top, Layout.itemSpacing)
        .frame(width: 420)
    }

    private var activated: some View {
        VStack(spacing: Layout.sectionSpacing) {
            HeroIcon(systemName: "checkmark.seal.fill", tint: .green)
            VStack(spacing: Layout.itemSpacing) {
                Text("Licensed ✓")
                    .font(.title3.weight(.semibold))
                Text("Thank you. RedactSnap is unlocked on this Mac.")
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            Button("Done", action: onDone)
                .keyboardShortcut(.defaultAction)
                .controlSize(.large)
        }
    }

    private var form: some View {
        VStack(spacing: Layout.sectionSpacing) {
            HeroIcon(systemName: "key.fill")
            VStack(spacing: Layout.itemSpacing) {
                Text("Enter License Key")
                    .font(.title3.weight(.semibold))
                Text(model.trialLine)
                    .foregroundColor(.secondary)
            }
            VStack(alignment: .leading, spacing: Layout.itemSpacing) {
                TextField("License key", text: $model.key)
                    .textFieldStyle(.roundedBorder)
                    .disableAutocorrection(true)
                if let message = model.errorMessage {
                    Label(message, systemImage: "exclamationmark.circle.fill")
                        .font(.callout)
                        .foregroundColor(.red)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            HStack(spacing: Layout.itemSpacing) {
                if let url = model.checkoutURL {
                    Button("Buy License…") { onBuy(url) }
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
                .disabled(!model.canActivate)
            }
            .controlSize(.large)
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
