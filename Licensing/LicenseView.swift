import SwiftUI

struct LicenseView: View {
    @ObservedObject var model: LicenseModel
    let onBuy: (URL) -> Void
    let onDone: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: model.isActivated ? "checkmark.seal.fill" : "eye.slash.fill")
                .font(.system(size: 40))
                .foregroundColor(model.isActivated ? .green : .primary)
            if model.isActivated {
                activated
            } else {
                form
            }
        }
        .padding(24)
        .frame(width: 400)
    }

    private var activated: some View {
        VStack(spacing: 14) {
            Text("Licensed ✓")
                .font(.headline)
            Text("Thank you. RedactSnap is unlocked on this Mac.")
                .multilineTextAlignment(.center)
            Button("Done", action: onDone)
                .keyboardShortcut(.defaultAction)
        }
    }

    private var form: some View {
        VStack(spacing: 14) {
            Text("Enter License Key")
                .font(.headline)
            Text(model.trialLine)
                .foregroundColor(.secondary)
            TextField("License key", text: $model.key)
                .textFieldStyle(.roundedBorder)
                .disableAutocorrection(true)
                .disabled(model.isActivating)
            if let message = model.errorMessage {
                Text(message)
                    .font(.callout)
                    .foregroundColor(.red)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack {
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
            Text("Activating sends your key and this Mac’s name to our payment provider, Polar. Your screenshots never leave this Mac.")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
