import AppKit

/// Bunyi singkat saat snap berhasil disalin. Dimuat saat dibutuhkan dan dilepas setelah selesai
/// (anggaran RAM idle); tanpa pengaturan, mengikuti volume sistem.
@MainActor
enum SnapSound {
    private static var current: NSSound?
    private static var generation = 0
    private static let startOffset: TimeInterval = 0.37

    private static var prepared: NSSound?

    private static func load() -> NSSound? {
        guard let url = Bundle.main.url(forResource: "snap", withExtension: "mp3", subdirectory: nil)
                ?? Bundle.main.url(forResource: "snap", withExtension: "mp3", subdirectory: "Sounds") else { return nil }
        return NSSound(contentsOf: url, byReference: false)
    }

    /// Memuat dan men-dekode bunyi lebih awal (dipanggil sebelum OCR). Dilepas lagi bila tidak jadi diputar.
    static func prepare() {
        guard prepared == nil else { return }
        prepared = load()
        DispatchQueue.main.asyncAfter(deadline: .now() + 6) { prepared = nil }
    }

    static func play() {
        #if DEBUG
        if ProcessInfo.processInfo.environment["RS_SILENT"] != nil { return }
        #endif
        guard let sound = prepared ?? load() else { return }
        prepared = nil
        current?.stop()
        current = sound
        generation += 1
        let mine = generation
        // Berkas ini diawali ±0,37 dtk desis pelan sebelum bunyi "snap" (puncak di 0,389 dtk): mulai
        // sedikit sebelum puncaknya supaya terdengar bersamaan dengan HUD.
        sound.currentTime = startOffset
        sound.play()
        // Dilepas setelah selesai (durasi ±1,9 dtk).
        DispatchQueue.main.asyncAfter(deadline: .now() + max(sound.duration - startOffset, 0) + 0.3) {
            if mine == generation { current = nil }
        }
    }
}
