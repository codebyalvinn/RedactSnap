import XCTest
@testable import RedactSnap

@MainActor
final class PermissionModelTests: XCTestCase {
    private var granted = false
    private var requestCount = 0

    private func makeModel(maxPolls: Int) -> PermissionModel {
        PermissionModel(
            isGranted: { self.granted },
            requestAccess: { self.requestCount += 1 },
            pollNanoseconds: 1_000_000,
            maxPolls: maxPolls
        )
    }

    private func wait(for step: PermissionStep, on model: PermissionModel) async {
        for _ in 0..<500 where model.step != step {
            try? await Task.sleep(nanoseconds: 2_000_000)
        }
        XCTAssertEqual(model.step, step)
    }

    func testOpeningSettingsRequestsAccessAndWaits() {
        let model = makeModel(maxPolls: 1000)
        model.openSystemSettings()
        XCTAssertEqual(requestCount, 1)
        XCTAssertEqual(model.step, .waiting)
        model.stopPolling()
    }

    func testMovesToRestartOnceGranted() async {
        let model = makeModel(maxPolls: 1000)
        model.openSystemSettings()
        granted = true
        await wait(for: .restart, on: model)
    }

    func testReturnsToIntroWhenPollingTimesOut() async {
        let model = makeModel(maxPolls: 3)
        model.openSystemSettings()
        await wait(for: .intro, on: model)
    }
}
