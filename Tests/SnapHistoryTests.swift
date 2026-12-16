import CryptoKit
import XCTest
@testable import RedactSnap

@MainActor
final class SnapHistoryTests: XCTestCase {
    private var clock = Date(timeIntervalSince1970: 1_000_000)
    private var store = InMemorySnapStore()
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        clock = Date(timeIntervalSince1970: 1_000_000)
        store = InMemorySnapStore()
        defaults = UserDefaults(suiteName: "SnapHistoryTests")
        defaults.removePersistentDomain(forName: "SnapHistoryTests")
    }

    private func makeHistory() -> SnapHistory {
        SnapHistory(store: store, defaults: defaults, now: { self.clock })
    }

    func testAddKeepsNewestFirstAndDefaultsToOneHour() {
        let history = makeHistory()
        XCTAssertEqual(history.retention, .oneHour)
        let first = history.add(png: Data([1]), redactedCount: 2)
        clock.addTimeInterval(5)
        let second = history.add(png: Data([2]), redactedCount: 0)
        XCTAssertEqual(history.entries.map(\.id), [second, first].compactMap { $0 })
    }

    func testEntriesExpireAfterRetention() {
        let history = makeHistory()
        history.add(png: Data([1]), redactedCount: 1)
        clock.addTimeInterval(3599)
        history.purgeExpired()
        XCTAssertEqual(history.entries.count, 1)
        clock.addTimeInterval(2)
        history.purgeExpired()
        XCTAssertTrue(history.entries.isEmpty)
        XCTAssertTrue(store.list().isEmpty, "file harus ikut terhapus")
    }

    private final class ReadOnlyStore: SnapStoring, @unchecked Sendable {
        let entry = SnapEntry(id: UUID(), createdAt: Date(timeIntervalSince1970: 1_000_000), redactedCount: 1)
        func save(_ entry: SnapEntry, payload: Data) -> Bool { false }
        func list() -> [SnapEntry] { [entry] }
        func load(id: UUID) -> Data? { nil }
        func delete(id: UUID) {}
        func deleteAll() {}
    }

    /// Mis. kunci Keychain hilang: pemanggil harus tahu, dan entri lama tidak diklaim berubah.
    func testFailedOverwriteIsReported() {
        let locked = ReadOnlyStore()
        let history = SnapHistory(store: locked, defaults: defaults, now: { self.clock })
        history.start()
        defer { history.terminate() }
        XCTAssertNil(history.replace(id: locked.entry.id, png: Data([9]), redactionCount: 5))
        XCTAssertEqual(history.entries.first?.redactedCount, 1)
        XCTAssertFalse(history.update(id: locked.entry.id, png: Data([9]), redactedCount: 5))
    }

    func testReplaceWithoutEntryKeepsTheSourceApp() throws {
        let id = try XCTUnwrap(makeHistory().replace(id: nil, png: Data([1]), redactionCount: 1, sourceApp: "Safari"))
        XCTAssertEqual(SnapPayload.decode(try XCTUnwrap(store.load(id: id))).sourceApp, "Safari")
    }

    /// Idle tanpa gambar = tanpa timer; ada gambar = satu timer sekali jalan ke kedaluwarsa terdekat.
    func testPurgeTimerExistsOnlyWhileSomethingCanExpire() throws {
        let history = makeHistory()
        history.start()
        defer { history.terminate() }
        XCTAssertNil(history.timer)
        let id = try XCTUnwrap(history.add(png: Data([1]), redactedCount: 1))
        let timer = try XCTUnwrap(history.timer)
        XCTAssertEqual(timer.timeInterval, 0, "tidak berulang")
        XCTAssertEqual(timer.fireDate.timeIntervalSinceNow, 3600.5, accuracy: 2)
        history.retention = .fiveMinutes
        XCTAssertEqual(try XCTUnwrap(history.timer).fireDate.timeIntervalSinceNow, 300.5, accuracy: 2)
        history.retention = .onQuit
        XCTAssertNil(history.timer, "tanpa batas waktu")
        history.retention = .fiveMinutes
        XCTAssertNotNil(history.timer)
        history.remove(id)
        XCTAssertNotNil(history.timer, "masih bisa di-undo, jadi file tetap harus kedaluwarsa")
        clock.addTimeInterval(301)
        history.purgeExpired()
        XCTAssertNil(history.timer)
    }

    func testTimerFiringDeletesTheExpiredSnap() async throws {
        let history = SnapHistory(store: store, defaults: defaults)
        _ = store.save(SnapEntry(id: UUID(), createdAt: Date().addingTimeInterval(-3599.5), redactedCount: 1), payload: Data([1]))
        history.start()
        defer { history.terminate() }
        XCTAssertEqual(history.entries.count, 1)
        for _ in 0..<60 where !history.entries.isEmpty { try await Task.sleep(nanoseconds: 100_000_000) }
        XCTAssertTrue(history.entries.isEmpty)
        XCTAssertTrue(store.list().isEmpty)
    }

    /// Mengubah batas jadi lebih pendek tidak menghapus gambar lama: jam mulai dari saat batas diubah.
    func testShorterRetentionRestartsTheClockFromTheChange() {
        let history = makeHistory()
        history.add(png: Data([1]), redactedCount: 1)
        clock.addTimeInterval(400)                    // gambar sudah 400 dtk (> 5 menit)
        history.retention = .fiveMinutes
        XCTAssertEqual(history.entries.count, 1, "tidak langsung hilang")
        XCTAssertEqual(makeHistory().retention, .fiveMinutes, "pilihan tersimpan")
        clock.addTimeInterval(299)
        history.purgeExpired()
        XCTAssertEqual(history.entries.count, 1)
        clock.addTimeInterval(2)                      // 5 menit sejak diubah
        history.purgeExpired()
        XCTAssertTrue(history.entries.isEmpty)
    }

    func testRetentionChangeTimeSurvivesRelaunchAndDoesNotDelayNewSnaps() {
        let history = makeHistory()
        history.retention = .fiveMinutes
        clock.addTimeInterval(100)
        let id = history.add(png: Data([1]), redactedCount: 0)      // diambil 100 dtk setelah perubahan
        let relaunched = makeHistory()
        relaunched.start()
        clock.addTimeInterval(301)                                   // 301 dtk sejak diambil
        relaunched.purgeExpired()
        XCTAssertFalse(relaunched.entries.contains { $0.id == id }, "gambar baru tetap dihitung dari saat diambil")
    }

    func testOffStoresNothingAndClearsExisting() {
        let history = makeHistory()
        history.add(png: Data([1]), redactedCount: 1)
        history.retention = .off
        XCTAssertTrue(store.list().isEmpty)
        XCTAssertNil(history.add(png: Data([2]), redactedCount: 1))
        XCTAssertTrue(store.list().isEmpty)
    }

    func testRemoveUndoRedo() {
        let history = makeHistory()
        let id = history.add(png: Data([1]), redactedCount: 1)!
        history.remove(id)
        XCTAssertTrue(history.entries.isEmpty)
        XCTAssertTrue(history.canUndo)
        XCTAssertFalse(history.canRedo)
        history.undo()
        XCTAssertEqual(history.entries.map(\.id), [id])
        XCTAssertTrue(history.canRedo)
        history.redo()
        XCTAssertTrue(history.entries.isEmpty)
        XCTAssertFalse(history.canRedo)
    }

    func testNewRemovalClearsRedo() {
        let history = makeHistory()
        let a = history.add(png: Data([1]), redactedCount: 1)!
        let b = history.add(png: Data([2]), redactedCount: 1)!
        history.remove(a)
        history.undo()
        XCTAssertTrue(history.canRedo)
        history.remove(b)
        XCTAssertFalse(history.canRedo)
    }

    func testRemoveAllIsOneUndoStep() {
        let history = makeHistory()
        for value in 0..<3 { history.add(png: Data([UInt8(value)]), redactedCount: 1) }
        history.removeAllEntries()
        XCTAssertTrue(history.entries.isEmpty)
        history.undo()
        XCTAssertEqual(history.entries.count, 3)
    }

    func testDeletedFileSurvivesUntilUndoDepthExceeded() {
        let history = makeHistory()
        let first = history.add(png: Data([1]), redactedCount: 1)!
        history.remove(first)
        XCTAssertNotNil(store.load(id: first), "masih bisa di-undo")
        for value in 0..<SnapHistory.maxUndoDepth {
            let id = history.add(png: Data([UInt8(10 + value)]), redactedCount: 1)!
            history.remove(id)
        }
        XCTAssertNil(store.load(id: first), "jatuh dari tumpukan undo = terhapus sungguhan")
    }

    func testTerminateRemovesTrashedAndOnQuitRemovesAll() {
        let history = makeHistory()
        let kept = history.add(png: Data([1]), redactedCount: 1)!
        let gone = history.add(png: Data([2]), redactedCount: 1)!
        history.remove(gone)
        history.terminate()
        XCTAssertNotNil(store.load(id: kept))
        XCTAssertNil(store.load(id: gone))
        history.retention = .onQuit
        history.terminate()
        XCTAssertTrue(store.list().isEmpty)
    }

    func testStartRestoresFromStoreAndDropsExpired() {
        let old = SnapEntry(id: UUID(), createdAt: clock.addingTimeInterval(-4000), redactedCount: 1)
        let fresh = SnapEntry(id: UUID(), createdAt: clock.addingTimeInterval(-60), redactedCount: 2)
        _ = store.save(old, payload: Data([1]))
        _ = store.save(fresh, payload: Data([2]))
        let history = makeHistory()
        history.start()
        XCTAssertEqual(history.entries.map(\.id), [fresh.id])
    }

    func testUpdateChangesCountAndImage() {
        let history = makeHistory()
        let id = history.add(png: Data([1]), redactedCount: 3)!
        history.update(id: id, png: Data([9]), redactedCount: 2)
        XCTAssertEqual(history.entries.first?.redactedCount, 2)
        XCTAssertEqual(store.load(id: id).map { SnapPayload.decode($0).png }, Data([9]))
    }

    func testEntryCapEvictsOldest() {
        let history = makeHistory()
        for value in 0..<(SnapHistory.maxEntries + 3) {
            clock.addTimeInterval(1)
            history.add(png: Data([UInt8(value)]), redactedCount: 0)
        }
        XCTAssertEqual(history.entries.count, SnapHistory.maxEntries)
        XCTAssertEqual(store.list().count, SnapHistory.maxEntries)
    }

    func testCopyOfUnreadableEntryRemovesIt() {
        let history = makeHistory()
        let id = history.add(png: Data([1, 2, 3]), redactedCount: 1)!
        let board = NSPasteboard(name: NSPasteboard.Name("SnapHistoryTests"))
        XCTAssertFalse(history.copy(id, to: board), "bukan PNG valid")
        XCTAssertTrue(history.entries.isEmpty)
    }
}

final class SnapStorageTests: XCTestCase {
    private var directory: URL!

    override func setUpWithError() throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent("snap-test-\(UUID().uuidString)")
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: directory)
    }

    func testFileNameRoundTrip() {
        let entry = SnapEntry(id: UUID(), createdAt: Date(timeIntervalSince1970: 1_700_000_000), redactedCount: 4)
        XCTAssertEqual(SnapFileName.parse(SnapFileName.make(entry)), entry)
        XCTAssertNil(SnapFileName.parse("bukan-file.snap"))
        XCTAssertNil(SnapFileName.parse("\(entry.id.uuidString).abc.4.snap"))
    }

    func testCipherRoundTripAndTamperDetection() {
        let key = SymmetricKey(size: .bits256)
        let sealed = SnapCipher.seal(Data("rahasia".utf8), key: key)!
        XCTAssertNil(sealed.range(of: Data("rahasia".utf8)), "plaintext tidak boleh terlihat")
        XCTAssertEqual(SnapCipher.open(sealed, key: key), Data("rahasia".utf8))
        XCTAssertNil(SnapCipher.open(sealed, key: SymmetricKey(size: .bits256)))
        var broken = sealed
        broken[broken.count - 1] ^= 0xFF
        XCTAssertNil(SnapCipher.open(broken, key: key))
    }

    func testDiskStoreEncryptsAndDeletes() throws {
        let store = DiskSnapStore(directory: directory, keys: FixedSnapKey())
        let entry = SnapEntry(id: UUID(), createdAt: Date(), redactedCount: 1)
        let png = Data("PNG-ISI-GAMBAR".utf8)
        XCTAssertTrue(store.save(entry, payload: png))
        let file = try XCTUnwrap(FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil).first)
        XCTAssertNil(try Data(contentsOf: file).range(of: png), "isi di disk harus terenkripsi")
        XCTAssertEqual(store.load(id: entry.id), png)
        // Menimpa dengan jumlah baru tidak meninggalkan file ganda.
        var updated = entry
        updated.redactedCount = 5
        XCTAssertTrue(store.save(updated, payload: png))
        XCTAssertEqual(store.list().count, 1)
        XCTAssertEqual(store.list().first?.redactedCount, 5)
        store.delete(id: entry.id)
        XCTAssertTrue(store.list().isEmpty)
    }

    func testDiskStoreFailsClosedWithoutKey() {
        let store = DiskSnapStore(directory: directory, keys: FixedSnapKey(nil))
        XCTAssertFalse(store.save(SnapEntry(id: UUID(), createdAt: Date(), redactedCount: 0), payload: Data([1])))
        XCTAssertFalse(FileManager.default.fileExists(atPath: directory.path))
    }
}

@MainActor
final class SnapHistoryReplaceTests: XCTestCase {
    private var clock = Date(timeIntervalSince1970: 2_000_000)
    private var store = InMemorySnapStore()
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        store = InMemorySnapStore()
        defaults = UserDefaults(suiteName: "SnapHistoryReplaceTests")
        defaults.removePersistentDomain(forName: "SnapHistoryReplaceTests")
    }

    private func makeHistory() -> SnapHistory {
        SnapHistory(store: store, defaults: defaults, now: { self.clock })
    }

    func testReplaceKeepsIDEpochAndSourceAppButUpdatesImageAndCount() throws {
        let history = makeHistory()
        let id = try XCTUnwrap(history.add(png: Data([1]), redactedCount: 2, sourceApp: "Slack"))
        let epoch = try XCTUnwrap(history.entries.first).createdAt
        clock.addTimeInterval(600)
        XCTAssertEqual(history.replace(id: id, png: Data([9, 9]), redactionCount: 5), id)
        XCTAssertEqual(history.entries.count, 1)
        let entry = try XCTUnwrap(history.entries.first)
        XCTAssertEqual(entry.id, id)
        XCTAssertEqual(entry.createdAt, epoch)
        XCTAssertEqual(entry.redactedCount, 5)
        XCTAssertEqual(history.pngData(for: id), Data([9, 9]))
        let payload = try XCTUnwrap(store.load(id: id))
        XCTAssertEqual(SnapPayload.decode(payload).sourceApp, "Slack")
    }

    func testReplaceAddsNewEntryWhenOriginalIsGone() throws {
        let history = makeHistory()
        let id = try XCTUnwrap(history.add(png: Data([1]), redactedCount: 1))
        history.remove(id)
        let new = history.replace(id: id, png: Data([2]), redactionCount: 0)
        XCTAssertNotNil(new)
        XCTAssertNotEqual(new, id)
        XCTAssertEqual(history.entries.count, 1)
    }

    func testReplaceWithNilIDOnlyAddsWhenRetentionAllows() {
        let history = makeHistory()
        history.retention = .off
        XCTAssertNil(history.replace(id: nil, png: Data([1]), redactionCount: 1))
        XCTAssertTrue(history.entries.isEmpty)
    }
}
