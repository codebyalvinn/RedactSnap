import AppKit

/// Umpan balik haptic trackpad (Force Touch). Tidak berefek di perangkat tanpa trackpad haptic.
@MainActor
enum Haptics {
    /// Klik ringan: membuka shelf, memilih kartu.
    static func tick() {
        NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
    }
    /// Pergantian level (pindah kartu dengan keyboard/scroll).
    static func select() {
        NSHapticFeedbackManager.defaultPerformer.perform(.levelChange, performanceTime: .now)
    }
}
