import AppKit
import Combine
import ImageIO
import os

/// Riwayat gambar hasil redaksi (Snap Clipboard): simpan, hapus, undo/redo, dan kedaluwarsa otomatis.
/// Isi gambar tidak pernah ada di RAM di sini; hanya metadata. Tanpa log konten.
@MainActor
final class SnapHistory: ObservableObject {
    private enum Action {
        case removed([UUID])
    }

    private static let logger = Logger(subsystem: "com.redactsnap.app", category: "history")
    static let maxEntries = 30
    static let maxUndoDepth = 10

    /// Entri yang terlihat, terbaru dulu.
    @Published private(set) var entries: [SnapEntry] = []
    @Published var retention: SnapRetention {
        didSet {
            guard retention != oldValue else { return }
            defaults.set(retention.rawValue, forKey: SnapRetention.defaultsKey)
            // Jam kedaluwarsa dimulai ulang dari saat batas diubah (gambar lama tidak langsung hilang).
            retentionChangedAt = now()
            defaults.set(retentionChangedAt?.timeIntervalSince1970, forKey: SnapRetention.changedAtKey)
            if retention == .off {
                store.deleteAll()
                all = []
                trashed = []
                undoStack = []
                redoStack = []
            }
            purgeExpired()
        }
    }
    @Published private(set) var canUndo = false
    @Published private(set) var canRedo = false

    private let store: SnapStoring
    private let defaults: UserDefaults
    private let now: () -> Date
    private var all: [SnapEntry] = []
    private var trashed: Set<UUID> = []
    private var undoStack: [Action] = []
    private var redoStack: [Action] = []
    /// Satu kali jalan, tepat saat gambar berikutnya kedaluwarsa; `nil` bila tidak ada yang perlu ditunggu.
    private(set) var timer: Timer?
    private var observers: [(center: NotificationCenter, token: NSObjectProtocol)] = []
    /// Kapan batas auto-delete terakhir diubah; `nil` = tidak pernah (umur dihitung dari saat gambar diambil).
    private var retentionChangedAt: Date?

    init(store: SnapStoring, defaults: UserDefaults = AppDefaults.store, now: @escaping () -> Date = Date.init) {
        self.store = store
        self.defaults = defaults
        self.now = now
        retention = defaults.string(forKey: SnapRetention.defaultsKey).flatMap(SnapRetention.init) ?? .default
        if let epoch = defaults.object(forKey: SnapRetention.changedAtKey) as? TimeInterval {
            retentionChangedAt = Date(timeIntervalSince1970: epoch)
        }
    }

    /// Dipanggil saat launch: muat yang tersisa, buang yang kedaluwarsa, dan jadwalkan pembersihan.
    func start() {
        all = store.list()
        if retention == .onQuit || retention == .off {
            store.deleteAll()
            all = []
        }
        purgeExpired()
        // Timer berhenti selama Mac tidur: periksa lagi saat bangun dan saat jam sistem diubah.
        let workspace = NSWorkspace.shared.notificationCenter
        observers = [
            (workspace, workspace.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.purgeExpired() }
            }),
            (.default, NotificationCenter.default.addObserver(forName: .NSSystemClockDidChange, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.purgeExpired() }
            })
        ]
    }

    /// Dipanggil saat quit: yang sudah dihapus user hilang betul, dan mode "saat quit" membersihkan semuanya.
    func terminate() {
        timer?.invalidate()
        observers.forEach { $0.center.removeObserver($0.token) }
        observers = []
        if retention == .onQuit || retention == .off {
            store.deleteAll()
        } else {
            trashed.forEach(store.delete)
        }
    }

    // MARK: Menyimpan

    /// Mengembalikan id entri baru, atau `nil` bila riwayat mati atau penyimpanan gagal.
    @discardableResult
    func add(png: Data, redactedCount: Int, sourceApp: String? = nil) -> UUID? {
        guard retention != .off else { return nil }
        let entry = SnapEntry(id: UUID(), createdAt: now(), redactedCount: redactedCount)
        guard store.save(entry, payload: SnapPayload(png: png, sourceApp: sourceApp).encoded()) else { return nil }
        all.insert(entry, at: 0)
        // Entri terlama di luar batas dibuang sungguhan.
        while all.count > Self.maxEntries, let oldest = all.last {
            hardDelete(oldest.id)
        }
        redoStack.removeAll()
        refresh()
        return entry.id
    }

    /// Hasil toggle di HUD: gambar di riwayat selalu sama dengan yang ada di clipboard.
    /// `false` bila gagal ditulis (mis. kunci Keychain hilang); entri lama dibiarkan.
    @discardableResult
    func update(id: UUID, png: Data, redactedCount: Int) -> Bool {
        guard let index = all.firstIndex(where: { $0.id == id }) else { return false }
        var entry = all[index]
        entry.redactedCount = redactedCount
        // Nama app sumber ikut dipertahankan.
        let sourceApp = store.load(id: id).flatMap { SnapPayload.decode($0).sourceApp }
        guard store.save(entry, payload: SnapPayload(png: png, sourceApp: sourceApp).encoded()) else {
            Self.logger.error("history update failed")
            return false
        }
        all[index] = entry
        refresh()
        return true
    }

    /// Hasil Editor (Done): menimpa entri yang sama dan mempertahankan epoch + nama app. Bila entri
    /// sudah hilang (kedaluwarsa/dihapus), menambah entri baru bila retensi mengizinkan.
    @discardableResult
    func replace(id: UUID?, png: Data, redactionCount: Int, sourceApp: String? = nil) -> UUID? {
        if let id, all.contains(where: { $0.id == id }), !trashed.contains(id) {
            return update(id: id, png: png, redactedCount: redactionCount) ? id : nil
        }
        return add(png: png, redactedCount: redactionCount, sourceApp: sourceApp)
    }

    // MARK: Menghapus, undo, redo

    func remove(_ id: UUID) {
        removeAll(ids: [id])
    }

    func removeAllEntries() {
        removeAll(ids: entries.map(\.id))
    }

    private func removeAll(ids: [UUID]) {
        let ids = ids.filter { !trashed.contains($0) }
        guard !ids.isEmpty else { return }
        trashed.formUnion(ids)
        push(.removed(ids))
        redoStack.removeAll()
        refresh()
    }

    func undo() {
        guard case .removed(let ids)? = undoStack.popLast() else { return }
        trashed.subtract(ids)
        redoStack.append(.removed(ids))
        refresh()
    }

    func redo() {
        guard case .removed(let ids)? = redoStack.popLast() else { return }
        trashed.formUnion(ids)
        undoStack.append(.removed(ids))
        refresh()
    }

    private func push(_ action: Action) {
        undoStack.append(action)
        // Yang jatuh dari tumpukan undo tidak bisa dipulihkan lagi: hapus sungguhan.
        while undoStack.count > Self.maxUndoDepth {
            if case .removed(let ids) = undoStack.removeFirst() {
                ids.filter(trashed.contains).forEach(hardDelete)
            }
        }
    }

    // MARK: Kedaluwarsa

    func purgeExpired() {
        if let lifetime = retention.lifetime {
            let current = now()
            all.filter { Self.expiry(of: $0, lifetime: lifetime, changedAt: retentionChangedAt) <= current }
                .forEach { hardDelete($0.id) }
        }
        refresh()
    }

    /// Umur dihitung sejak gambar diambil, atau sejak batas diubah bila itu lebih baru.
    private static func expiry(of entry: SnapEntry, lifetime: TimeInterval, changedAt: Date?) -> Date {
        max(entry.createdAt, changedAt ?? .distantPast).addingTimeInterval(lifetime)
    }

    private func scheduleNextPurge() {
        timer?.invalidate()
        timer = nil
        guard let lifetime = retention.lifetime,
              let next = all.map({ Self.expiry(of: $0, lifetime: lifetime, changedAt: retentionChangedAt) }).min() else { return }
        let timer = Timer(timeInterval: max(next.timeIntervalSince(now()), 0) + 0.5, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.purgeExpired() }
        }
        timer.tolerance = 2
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func hardDelete(_ id: UUID) {
        store.delete(id: id)
        all.removeAll { $0.id == id }
        trashed.remove(id)
    }

    private func refresh() {
        let live = Set(all.map(\.id))
        undoStack = undoStack.compactMap { Self.prune($0, keeping: live) }
        redoStack = redoStack.compactMap { Self.prune($0, keeping: live) }
        entries = all.filter { !trashed.contains($0.id) }
        canUndo = !undoStack.isEmpty
        canRedo = !redoStack.isEmpty
        scheduleNextPurge()
    }

    private static func prune(_ action: Action, keeping live: Set<UUID>) -> Action? {
        guard case .removed(let ids) = action else { return action }
        let remaining = ids.filter(live.contains)
        return remaining.isEmpty ? nil : .removed(remaining)
    }

    // MARK: Membaca

    /// Menyalin gambar kembali ke clipboard. `false` bila file hilang atau tidak terbaca.
    @discardableResult
    func copy(_ id: UUID, to pasteboard: NSPasteboard = .general) -> Bool {
        guard let png = pngData(for: id), let payload = PasteboardWriter.payload(fromPNG: png) else {
            // Tidak bisa dibuka (kunci hilang atau file rusak): buang agar tidak jadi baris mati.
            hardDelete(id)
            refresh()
            return false
        }
        return PasteboardWriter.write(payload, to: pasteboard)
    }

    /// PNG hasil redaksi (untuk drag-out, salin, dan Recall HUD).
    func pngData(for id: UUID) -> Data? {
        store.load(id: id).map { SnapPayload.decode($0).png }
    }

    /// Isi kartu: thumbnail, nama app sumber, dan ukuran asli. Dibuat di background, tidak disimpan di sini.
    nonisolated func card(for id: UUID, maxPixel: Int = 452) async -> SnapCard? {
        let store = self.store
        return await Task.detached(priority: .userInitiated) { () -> SnapCard? in
            guard let data = store.load(id: id) else { return nil }
            let payload = SnapPayload.decode(data)
            guard let source = CGImageSourceCreateWithData(payload.png as CFData, nil) else { return nil }
            let options: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceShouldCacheImmediately: true,
                kCGImageSourceThumbnailMaxPixelSize: maxPixel
            ]
            guard let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
            let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
            let size = CGSize(width: properties?[kCGImagePropertyPixelWidth] as? CGFloat ?? CGFloat(thumbnail.width),
                              height: properties?[kCGImagePropertyPixelHeight] as? CGFloat ?? CGFloat(thumbnail.height))
            return SnapCard(thumbnail: thumbnail, sourceApp: payload.sourceApp, pixelSize: size)
        }.value
    }
}
