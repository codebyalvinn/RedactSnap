import Foundation

/// File PNG sementara untuk drag-out. Dibersihkan saat app dibuka dan ditutup.
struct DragFileStore {
    var directory = FileManager.default.temporaryDirectory
        .appendingPathComponent("RedactSnap-drag", isDirectory: true)

    /// Tiap drag memakai subfolder sendiri, agar nama file tetap rapi tanpa saling menimpa.
    func write(_ png: Data, date: Date = Date()) -> URL? {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd 'at' HH.mm.ss"
        let folder = directory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let url = folder.appendingPathComponent("RedactSnap \(formatter.string(from: date)).png")
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try png.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    func cleanUp() {
        try? FileManager.default.removeItem(at: directory)
    }
}
