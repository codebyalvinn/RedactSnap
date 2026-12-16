import XCTest
@testable import RedactSnap

final class AppDefaultsTests: XCTestCase {
    /// Test tidak boleh menyentuh preferensi, trial, lisensi, atau riwayat asli pengguna.
    func testUnitTestsNeverUseTheRealUserData() {
        XCTAssertNotNil(AppDefaults.suite)
        XCTAssertFalse(AppDefaults.store === UserDefaults.standard)
        XCTAssertNotEqual(DiskSnapStore.defaultDirectory(suffix: AppDefaults.suite), DiskSnapStore.defaultDirectory())
    }
}
