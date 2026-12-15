import SwiftUI

private struct GuideFrameKey: PreferenceKey {
    static var defaultValue: CGRect = .zero
    static func reduce(value: inout CGRect, nextValue: () -> CGRect) { value = nextValue() }
}

/// Isi dropdown ikon menu bar: Snap Clipboard di atas, lalu menu.
struct MenuPanelView: View {
    static let width: CGFloat = 320

    @ObservedObject var model: MenuModel

    var body: some View {
        VStack(spacing: 0) {
            SnapClipboardView(history: model.history)
            Divider().opacity(0.5).padding(.horizontal, 12).padding(.vertical, 2)
            VStack(spacing: 1) {
                MenuRow(symbol: "viewfinder", title: "Redact Area", action: model.actions.redactArea) {
                    Text(model.isHotKeyAvailable ? "⌘⇧X" : "⌘⇧X unavailable")
                        .font(.system(size: 11)).foregroundColor(.secondary)
                }
                if model.needsPermission {
                    MenuRow(symbol: "lock.shield", title: "Grant Screen Recording…", action: model.actions.grantPermission)
                }
                MenuRow(symbol: model.isLicensed ? "checkmark.seal" : "hourglass", title: model.licenseTitle, isDisabled: true)
                if !model.isLicensed {
                    MenuRow(symbol: "key", title: "Enter License Key…", action: model.actions.enterLicense)
                }
                guideRow
                MenuRow(symbol: "info.circle", title: "About RedactSnap", action: model.actions.showAbout)
                MenuRow(symbol: "power", title: "Quit", action: model.actions.quit) {
                    Text("⌘Q").font(.system(size: 11)).foregroundColor(.secondary)
                }
                .keyboardShortcut("q", modifiers: .command)
            }
            .padding(6)
        }
        .coordinateSpace(name: "panel")
        .frame(width: Self.width)
        .background(MenuPanelBackground())
        .onPreferenceChange(GuideFrameKey.self) { model.guideRowFrame = $0 }
    }

    private var guideRow: some View {
        MenuRow(symbol: "book", title: "Guide", isHighlighted: model.isGuideVisible, action: model.onGuideClick) {
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.secondary)
        }
        .background(GeometryReader { proxy in
            Color.clear.preference(key: GuideFrameKey.self, value: proxy.frame(in: .named("panel")))
        })
        .onHover(perform: model.onGuideRowHover)
    }
}
