import Foundation

/// Menjamin continuation dilanjutkan tepat sekali walau hasil dan timeout berlomba.
final class SingleResume<Value: Sendable>: @unchecked Sendable {
    private let lock = NSLock()
    private var continuation: CheckedContinuation<Value, Error>?

    init(_ continuation: CheckedContinuation<Value, Error>) {
        self.continuation = continuation
    }

    /// `true` bila panggilan ini yang melanjutkan.
    @discardableResult
    func resume(with result: Result<Value, Error>) -> Bool {
        lock.lock()
        let pending = continuation
        continuation = nil
        lock.unlock()
        pending?.resume(with: result)
        return pending != nil
    }
}
