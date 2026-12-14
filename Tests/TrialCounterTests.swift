import XCTest
@testable import RedactSnap

final class TrialCounterTests: XCTestCase {
    private let suite = "com.redactsnap.app.tests.trial"
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        defaults = UserDefaults(suiteName: suite)
        defaults.removePersistentDomain(forName: suite)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suite)
        super.tearDown()
    }

    func testTwentyRedactionsThenBlocked() {
        let gate = LicenseGate(defaults: defaults)
        XCTAssertEqual(gate.menuTitle, "Trial: 20 of 20 left")
        for _ in 0..<19 { gate.recordSuccessfulRedaction() }
        XCTAssertTrue(gate.canRedact)
        XCTAssertEqual(gate.menuTitle, "Trial: 1 of 20 left")
        gate.recordSuccessfulRedaction()
        gate.recordSuccessfulRedaction()
        XCTAssertFalse(gate.canRedact)
        XCTAssertEqual(gate.trial.used, 20)
    }

    func testCountSurvivesNewInstance() {
        LicenseGate(defaults: defaults).recordSuccessfulRedaction()
        XCTAssertEqual(LicenseGate(defaults: defaults).trial.remaining, 19)
    }

    func testLicenseUnlocksAndStopsCounting() {
        let gate = LicenseGate(defaults: defaults)
        for _ in 0..<20 { gate.recordSuccessfulRedaction() }
        gate.store.save(LicenseActivation(id: "activation-1"))
        XCTAssertTrue(LicenseGate(defaults: defaults).canRedact)
        XCTAssertEqual(gate.menuTitle, "Licensed ✓")
        gate.recordSuccessfulRedaction()
        XCTAssertEqual(gate.trial.used, 20)
    }
}
