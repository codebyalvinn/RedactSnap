import XCTest
@testable import RedactSnap

@MainActor
final class LicenseModelTests: XCTestCase {
    private final class FakeProvider: LicenseProvider {
        var result: Result<LicenseActivation, LicenseError> = .success(LicenseActivation(id: "a-1"))
        private(set) var calls: [(key: String, label: String)] = []

        func activate(key: String, label: String) async throws -> LicenseActivation {
            calls.append((key, label))
            return try result.get()
        }
    }

    private let suite = "com.redactsnap.app.tests.license"
    private var defaults: UserDefaults!
    private let provider = FakeProvider()

    override func setUp() async throws {
        defaults = UserDefaults(suiteName: suite)
        defaults.removePersistentDomain(forName: suite)
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suite)
    }

    private func makeModel() -> LicenseModel {
        LicenseModel(gate: LicenseGate(defaults: defaults), provider: provider,
                     checkoutURL: nil, deviceName: { "Test Mac" })
    }

    func testSuccessTrimsKeyAndPersists() async {
        let model = makeModel()
        model.key = "  RSNAP-TEST \n"
        await model.activate()
        XCTAssertTrue(model.isActivated)
        XCTAssertEqual(provider.calls.map(\.key), ["RSNAP-TEST"])
        XCTAssertEqual(provider.calls.map(\.label), ["Test Mac"])
        XCTAssertTrue(LicenseGate(defaults: defaults).isLicensed)
        XCTAssertTrue(makeModel().isActivated)
    }

    func testFailureShowsMessageAndStaysLocked() async {
        provider.result = .failure(.offline)
        let model = makeModel()
        model.key = "RSNAP-TEST"
        await model.activate()
        XCTAssertFalse(model.isActivated)
        XCTAssertFalse(model.isActivating)
        XCTAssertEqual(model.errorMessage, "Check your connection and try again.")
        XCTAssertFalse(LicenseGate(defaults: defaults).isLicensed)
    }

    func testEmptyKeyNeverReachesNetwork() async {
        let model = makeModel()
        model.key = "   "
        XCTAssertFalse(model.canActivate)
        await model.activate()
        XCTAssertTrue(provider.calls.isEmpty)
    }

    func testUnconfiguredBuildSaysSo() async {
        let model = LicenseModel(gate: LicenseGate(defaults: defaults), provider: nil,
                                 checkoutURL: nil, deviceName: { "Test Mac" })
        model.key = "RSNAP-TEST"
        await model.activate()
        XCTAssertEqual(model.errorMessage, LicenseError.notConfigured.message)
    }
}
