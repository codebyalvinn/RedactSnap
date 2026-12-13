import XCTest
@testable import RedactSnap

final class ScreenAccessProbeTests: XCTestCase {
    /// Instance anak harus langsung keluar, bukan menjadi app menu bar kedua.
    func testChildProcessAnswersAndExits() async {
        let finished = expectation(description: "probe selesai")
        Task {
            _ = await ScreenAccessProbe.run()
            finished.fulfill()
        }
        await fulfillment(of: [finished], timeout: 10)
    }
}
