import Foundation

/// Penyimpanan gambar Snap Clipboard.
protocol SnapStoring: Sendable {
    /// `payload` = `SnapPayload.encoded()`. Menimpa entri dengan `id` yang sama. `false` bila gagal (mis. kunci tidak tersedia).
    func save(_ entry: SnapEntry, payload: Data) -> Bool
    func list() -> [SnapEntry]
    func load(id: UUID) -> Data?
    func delete(id: UUID)
    func deleteAll()
}

/// File terenkripsi di `~/Library/Caches/<bundle>/SnapClipboard`. Tanpa isi gambar di log.
final class DiskSnapStore: SnapStoring, @unchecked Sendable {
    private let directory: URL
    private let keys: SnapKeyProviding
    private let fileManager = FileManager.default

    init(directory: URL, keys: SnapKeyProviding) {
        self.directory = directory
        self.keys = keys
    }

    static func defaultDirectory(suffix: String? = nil) -> URL {
        let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        let name = "SnapClipboard" + (suffix.map { "-\($0)" } ?? "")
        return caches.appendingPathComponent("com.redactsnap.app", isDirectory: true)
            .appendingPathComponent(name, isDirectory: true)
    }

    func save(_ entry: SnapEntry, payload: Data) -> Bool {
        guard let key = keys.key(), let sealed = SnapCipher.seal(payload, key: key) else { return false }
        do {
            try fileManager.createDirectory(at: directory, withIntermediateDirectories: true,
                                            attributes: [.posixPermissions: 0o700])
            let target = directory.appendingPathComponent(SnapFileName.make(entry))
            try sealed.write(to: target, options: .atomic)
            try? fileManager.setAttributes([.posixPermissions: 0o600], ofItemAtPath: target.path)
            // Nama file memuat jumlah redaksi; buang versi lama dengan id yang sama.
            for url in files() where url.lastPathComponent != target.lastPathComponent
                && SnapFileName.parse(url.lastPathComponent)?.id == entry.id {
                try? fileManager.removeItem(at: url)
            }
            return true
        } catch {
            return false
        }
    }

    func list() -> [SnapEntry] {
        files().compactMap { SnapFileName.parse($0.lastPathComponent) }
            .sorted { $0.createdAt > $1.createdAt }
    }

    func load(id: UUID) -> Data? {
        guard let key = keys.key(),
              let url = files().first(where: { SnapFileName.parse($0.lastPathComponent)?.id == id }),
              let sealed = try? Data(contentsOf: url) else { return nil }
        return SnapCipher.open(sealed, key: key)
    }

    func delete(id: UUID) {
        for url in files() where SnapFileName.parse(url.lastPathComponent)?.id == id {
            try? fileManager.removeItem(at: url)
        }
    }

    func deleteAll() {
        for url in files() { try? fileManager.removeItem(at: url) }
    }

    private func files() -> [URL] {
        let urls = (try? fileManager.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
        return urls.filter { $0.pathExtension == SnapFileName.fileExtension }
    }
}

#if DEBUG
/// Untuk test dan pratinjau tangkapan layar.
final class InMemorySnapStore: SnapStoring, @unchecked Sendable {
    private let lock = NSLock()
    private var items: [UUID: (entry: SnapEntry, payload: Data)] = [:]

    func save(_ entry: SnapEntry, payload: Data) -> Bool {
        lock.lock(); defer { lock.unlock() }
        items[entry.id] = (entry, payload)
        return true
    }

    func list() -> [SnapEntry] {
        lock.lock(); defer { lock.unlock() }
        return items.values.map(\.entry).sorted { $0.createdAt > $1.createdAt }
    }

    func load(id: UUID) -> Data? {
        lock.lock(); defer { lock.unlock() }
        return items[id]?.payload
    }

    func delete(id: UUID) {
        lock.lock(); defer { lock.unlock() }
        items[id] = nil
    }

    func deleteAll() {
        lock.lock(); defer { lock.unlock() }
        items.removeAll()
    }
}
#endif
