import AppKit

/// Bunyi singkat saat snap berhasil disalin. Dimuat saat dibutuhkan dan dilepas setelah selesai
/// (anggaran RAM idle); tanpa pengaturan, mengikuti volume sistem.
@MainActor
enum SnapSound {
    private static var current: NSSound?
    private static var generation = 0

    static func play() {
        #if DEBUG
        if ProcessInfo.processInfo.environment["RS_SILENT"] != nil { return }
        #endif
        guard let url = Bundle.main.url(forResource: "snap", withExtension: "mp3", subdirectory: nil)
                ?? Bundle.main.url(forResource: "snap", withExtension: "mp3", subdirectory: "Sounds"),
              let sound = NSSound(contentsOf: url, byReference: false) else { return }
        current?.stop()
        current = sound
        generation += 1
        let mine = generation
        sound.play()
        // Dilepas setelah selesai (durasi ±1,9 dtk).
        DispatchQueue.main.asyncAfter(deadline: .now() + sound.duration + 0.3) {
            if mine == generation { current = nil }
        }
    }
}
