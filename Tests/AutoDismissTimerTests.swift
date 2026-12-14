import XCTest
@testable import RedactSnap

@MainActor
final class AutoDismissTimerTests: XCTestCase {
    private var fired = 0

    private func sleep(_ seconds: Double) async throws {
        try await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
    }

    private func makeTimer() -> AutoDismissTimer {
        let timer = AutoDismissTimer(seconds: 0.2)
        timer.onFire = { self.fired += 1 }
        return timer
    }

    func testFiresOnceAfterDelay() async throws {
        let timer = makeTimer()
        timer.start()
        try await sleep(0.5)
        XCTAssertEqual(fired, 1)
    }

    func testCancelWhileHoveringPreventsDismiss() async throws {
        let timer = makeTimer()
        timer.start()
        timer.cancel()
        try await sleep(0.5)
        XCTAssertEqual(fired, 0)
    }

    func testRestartCountsFromTheBeginning() async throws {
        let timer = makeTimer()
        timer.start()
        try await sleep(0.12)
        timer.start()
        try await sleep(0.12)
        XCTAssertEqual(fired, 0)
        try await sleep(0.3)
        XCTAssertEqual(fired, 1)
    }
}
