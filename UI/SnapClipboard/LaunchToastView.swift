import SwiftUI

/// Toast sekali pada peluncuran pertama: tahu di mana app berada, dan tawaran Open at Login.
struct LaunchToastView: View {
    static let width: CGFloat = 300

    @ObservedObject var model: ShelfModel
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                Image("MenuBarIcon").renderingMode(.template).resizable().frame(width: 18, height: 18).foregroundColor(Brand.blue)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("RedactSnap lives here.").font(.system(size: 13, weight: .semibold))
                    Text("Press ⌘⇧X to redact an area.").font(.system(size: 12)).foregroundColor(.secondary)
                }
                Spacer(minLength: 0)
                HUDCloseButton(action: onClose)
            }
            Button {
                model.setOpensAtLogin(!model.opensAtLogin)
            } label: {
                Label(model.opensAtLogin ? "Opens at Login ✓" : "Open at Login",
                      systemImage: model.opensAtLogin ? "checkmark" : "power.circle")
            }
            .buttonStyle(CapsuleButtonStyle())
            .font(.system(size: 12))
        }
        .padding(14)
        .frame(width: Self.width, alignment: .leading)
        .background(MenuPanelBackground())
        .onAppear { model.refreshLogin() }
    }
}
