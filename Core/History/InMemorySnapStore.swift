import Foundation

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
