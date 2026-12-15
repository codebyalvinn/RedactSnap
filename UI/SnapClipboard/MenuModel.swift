import Combine
import CoreGraphics
import Foundation

/// Aksi yang dipicu dari panel menu bar.
struct MenuActions {
    var redactArea: () -> Void = {}
    var grantPermission: () -> Void = {}
    var enterLicense: () -> Void = {}
    var showAbout: () -> Void = {}
    var quit: () -> Void = {}
}

/// Keadaan yang ditampilkan panel menu bar.
@MainActor
final class MenuModel: ObservableObject {
    let history: SnapHistory
    var actions: MenuActions
    let isHotKeyAvailable: Bool

    @Published var licenseTitle = ""
    @Published var isLicensed = false
    @Published var needsPermission = false
    @Published private(set) var isGuideVisible = false
    /// Letak baris Guide di dalam panel (titik asal kiri-atas), untuk menempatkan jendela panduan.
    var guideRowFrame: CGRect = .zero

    /// Dipasang controller.
    var onGuideRowHover: (Bool) -> Void = { _ in }
    var onGuideClick: () -> Void = {}
    var onCopied: () -> Void = {}

    init(history: SnapHistory, actions: MenuActions = MenuActions(), isHotKeyAvailable: Bool) {
        self.history = history
        self.actions = actions
        self.isHotKeyAvailable = isHotKeyAvailable
    }

    func setGuideVisible(_ visible: Bool) {
        isGuideVisible = visible
    }
}
