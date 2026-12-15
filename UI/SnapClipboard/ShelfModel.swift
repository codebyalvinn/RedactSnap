import AppKit
import Combine

/// Aksi dari shelf dan flyout ke app.
struct ShelfActions {
    var redactArea: () -> Void = {}
    var recall: () -> Void = {}
    var enterLicense: () -> Void = {}
    var buy: () -> Void = {}
    var showAbout: () -> Void = {}
    var quit: () -> Void = {}
    var edit: (UUID) -> Void = { _ in }
}

/// Keadaan Snap Shelf dan flyout-nya. Kartu hanya dimuat saat terlihat dan dilepas saat shelf ditutup.
@MainActor
final class ShelfModel: ObservableObject {
    static let undoToastSeconds: TimeInterval = 5

    let history: SnapHistory
    var actions = ShelfActions()
    let isHotKeyAvailable: Bool
    let isRecallAvailable: Bool
    private let loginItem: LoginItemControlling

    @Published var selectedID: UUID?
    /// Animasi masuk/keluar kartu aktif hanya setelah shelf selesai terbuka; saat dibuka, kartu langsung
    /// di tempat supaya potret Genie sama dengan jendela asli.
    @Published var animatesEntries = false
    @Published private(set) var copiedID: UUID?
    @Published private(set) var draggingID: UUID?
    @Published private(set) var showUndoToast = false
    @Published var canScrollLeft = false
    @Published var canScrollRight = false
    /// Indeks baris flyout yang disorot keyboard.
    @Published var flyoutSelection: Int?
    @Published private(set) var isFlyoutOpen = false
    @Published private(set) var isGuideOpen = false
    @Published private(set) var opensAtLogin = false
    @Published private(set) var loginError: String?
    @Published var licenseTitle = ""
    @Published var isLicensed = false
    @Published var canBuy = false

    /// Dipasang controller.
    var onMenuHover: (Bool) -> Void = { _ in }
    var onMenuClick: () -> Void = {}
    var onGuideHover: (Bool) -> Void = { _ in }
    var onGuideClick: () -> Void = {}
    var onFlyoutHover: (Bool) -> Void = { _ in }
    var onCardDrag: (UUID, DragPhase) -> Void = { _, _ in }
    var onCardDragBegan: (UUID, CGRect) -> Void = { _, _ in }
    var cardSnapshotProvider: (UUID) -> CGImage? = { _ in nil }

    private var copyTask: Task<Void, Never>?
    private var undoTask: Task<Void, Never>?

    init(history: SnapHistory, isHotKeyAvailable: Bool, isRecallAvailable: Bool,
         loginItem: LoginItemControlling = SystemLoginItem()) {
        self.history = history
        self.isHotKeyAvailable = isHotKeyAvailable
        self.isRecallAvailable = isRecallAvailable
        self.loginItem = loginItem
    }

    var ids: [UUID] { history.entries.map(\.id) }

    var headerTitle: String {
        let count = history.entries.count
        let noun = count == 1 ? "snap" : "snaps"
        guard history.retention != .off else { return "Snap history is off" }
        return "\(count) \(noun) · auto-delete \(history.retention.compactTitle)"
    }

    func refreshLogin() {
        opensAtLogin = loginItem.isEnabled
    }

    func setOpensAtLogin(_ enabled: Bool) {
        do {
            try loginItem.setEnabled(enabled)
            loginError = nil
        } catch {
            loginError = "Couldn't change Login Items"
        }
        // Selalu tampilkan keadaan sebenarnya dari sistem.
        opensAtLogin = loginItem.isEnabled
    }

    func setFlyoutOpen(_ open: Bool) {
        isFlyoutOpen = open
        if open { refreshLogin() } else { flyoutSelection = nil }
    }

    func setGuideOpen(_ open: Bool) {
        isGuideOpen = open
    }

    func setDragging(_ id: UUID?) {
        draggingID = id
    }

    // MARK: Aksi kartu

    func edit(_ id: UUID) {
        actions.edit(id)
    }

    func copy(_ id: UUID) {
        guard history.copy(id) else { return }
        selectedID = id
        copiedID = id
        copyTask?.cancel()
        copyTask = Task {
            try? await Task.sleep(nanoseconds: 1_400_000_000)
            guard !Task.isCancelled else { return }
            copiedID = nil
        }
    }

    func delete(_ id: UUID) {
        let before = ids
        history.remove(id)
        selectedID = selectedID == id ? ShelfNavigation.selection(afterRemoving: id, from: before) : selectedID
        flashUndo()
    }

    func clearHistory() {
        history.removeAllEntries()
        selectedID = nil
        flashUndo()
    }

    func undo() {
        history.undo()
        showUndoToast = history.canUndo && showUndoToast
    }

    func redo() {
        history.redo()
    }

    func move(_ direction: ShelfNavigation.Direction) {
        selectedID = ShelfNavigation.move(from: selectedID, in: ids, direction)
    }

    func reconcileSelection() {
        selectedID = ShelfNavigation.reconcile(selectedID, with: ids)
    }

    private func flashUndo() {
        guard history.canUndo else { return }
        showUndoToast = true
        undoTask?.cancel()
        undoTask = Task {
            try? await Task.sleep(nanoseconds: UInt64(Self.undoToastSeconds * 1_000_000_000))
            guard !Task.isCancelled else { return }
            showUndoToast = false
        }
    }

    func reset() {
        copyTask?.cancel()
        undoTask?.cancel()
        selectedID = nil
        animatesEntries = false
        copiedID = nil
        draggingID = nil
        showUndoToast = false
        canScrollLeft = false
        canScrollRight = false
        flyoutSelection = nil
        isFlyoutOpen = false
        isGuideOpen = false
    }
}

extension SnapRetention {
    /// Untuk header shelf: "1 h", "5 min", "off", "on quit".
    var compactTitle: String {
        switch self {
        case .off: return "off"
        case .fiveMinutes: return "5 min"
        case .fifteenMinutes: return "15 min"
        case .thirtyMinutes: return "30 min"
        case .oneHour: return "1 h"
        case .onQuit: return "on quit"
        }
    }
}
