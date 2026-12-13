import Combine

/// State modal izin dan polling. Akses sistem disuntikkan agar bisa dites tanpa TCC.
@MainActor
final class PermissionModel: ObservableObject {
    @Published private(set) var step: PermissionStep = .intro

    private let isGranted: @MainActor () async -> Bool
    private let requestAccess: () -> Void
    private let pollNanoseconds: UInt64
    private let maxPolls: Int
    private var pollingTask: Task<Void, Never>?

    /// Default: cek tiap 1 dtk, maksimal 2 menit.
    init(
        isGranted: @escaping @MainActor () async -> Bool,
        requestAccess: @escaping () -> Void,
        pollNanoseconds: UInt64 = 1_000_000_000,
        maxPolls: Int = 120
    ) {
        self.isGranted = isGranted
        self.requestAccess = requestAccess
        self.pollNanoseconds = pollNanoseconds
        self.maxPolls = maxPolls
    }

    func openSystemSettings() {
        requestAccess()
        step = .waiting
        pollingTask?.cancel()
        pollingTask = Task { [weak self, pollNanoseconds, maxPolls] in
            for _ in 0..<maxPolls {
                try? await Task.sleep(nanoseconds: pollNanoseconds)
                guard !Task.isCancelled, let self else { return }
                let granted = await self.isGranted()
                guard !Task.isCancelled else { return }
                if granted {
                    self.step = .restart
                    return
                }
            }
            self?.step = .intro
        }
    }

    func stopPolling() {
        pollingTask?.cancel()
        pollingTask = nil
    }
}
