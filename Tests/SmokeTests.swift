import XCTest

/// Test dijalankan di dalam host app, jadi `Bundle.main` adalah RedactSnap.app.
final class SmokeTests: XCTestCase {
    func testBundleIdentifier() {
        XCTAssertEqual(Bundle.main.bundleIdentifier, "com.redactsnap.app")
    }

    func testRunsAsMenuBarOnlyApp() {
        XCTAssertEqual(Bundle.main.object(forInfoDictionaryKey: "LSUIElement") as? Bool, true)
    }

    func testScreenCaptureUsageDescriptionIsPresent() {
        let description = Bundle.main.object(forInfoDictionaryKey: "NSScreenCaptureUsageDescription") as? String
        XCTAssertFalse((description ?? "").isEmpty)
    }
}
