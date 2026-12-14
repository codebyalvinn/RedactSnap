/// Hitung mundur yang bisa dibatalkan dan dimulai ulang.
@MainActor
final class AutoDismissTimer {
    private let nanoseconds: UInt64
    private var task: Task<Void, Never>?
    var onFire: (() -> Void)?

    init(seconds: Double = 8) {
        nanoseconds = UInt64(seconds * 1_000_000_000)
    }

    /// Selalu mulai dari penuh.
    func start() {
        cancel()
        task = Task { [weak self, nanoseconds] in
            try? await Task.sleep(nanoseconds: nanoseconds)
            guard !Task.isCancelled else { return }
            self?.onFire?()
        }
    }

    func cancel() {
        task?.cancel()
        task = nil
    }
}
