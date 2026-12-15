import Foundation

/// Aturan buka/tutup flyout (dan jendela Guide): hover membuka setelah jeda, keluar menutup setelah jeda,
/// klik mengunci, klik lagi melepas. Murni; jeda dijalankan oleh pemanggil.
struct FlyoutLogic: Equatable {
    static let openDelay: TimeInterval = 0.12
    static let closeDelay: TimeInterval = 0.25

    private(set) var isTriggerHovered = false
    private(set) var isFlyoutHovered = false
    private(set) var isPinned = false
    /// Setelah klik melepas kunci, kursor yang masih di tombol tidak boleh langsung membuka lagi.
    private var isSuppressed = false

    var isWanted: Bool {
        isPinned || ((isTriggerHovered || isFlyoutHovered) && !isSuppressed)
    }

    mutating func triggerHover(_ inside: Bool) {
        isTriggerHovered = inside
        if !inside { isSuppressed = false }
    }

    mutating func flyoutHover(_ inside: Bool) {
        isFlyoutHovered = inside
    }

    mutating func click() {
        if isPinned {
            isPinned = false
            isSuppressed = true
        } else {
            isPinned = true
        }
    }

    mutating func reset() {
        self = FlyoutLogic()
    }

    var delay: TimeInterval { isWanted ? Self.openDelay : Self.closeDelay }
}
