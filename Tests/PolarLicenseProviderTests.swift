import XCTest
@testable import RedactSnap

/// Tanpa jaringan: hanya bentuk request dan pembacaan respons (fixture meniru Polar sandbox).
final class PolarLicenseProviderTests: XCTestCase {
    private func parse(_ status: Int, _ body: String) throws -> LicenseActivation {
        try PolarLicenseProvider.parse(status: status, data: Data(body.utf8))
    }

    func testSuccessReadsActivationID() throws {
        let body = """
        {"id":"15a9ef6f-0000-0000-0000-000000000000","license_key_id":"4e5ed527","label":"Test Mac",
         "meta":{},"created_at":"2026-12-14T04:29:16Z","modified_at":null,
         "license_key":{"status":"granted","limit_activations":3,"expires_at":null}}
        """
        XCTAssertEqual(try parse(200, body).id, "15a9ef6f-0000-0000-0000-000000000000")
    }

    func testErrorStatuses() {
        let cases: [(Int, LicenseError)] = [
            (403, .refused), (404, .unknownKey), (422, .invalidKey), (500, .server), (429, .server)
        ]
        for (status, expected) in cases {
            XCTAssertThrowsError(try parse(status, #"{"error":"x","detail":"y"}"#), "status \(status)") {
                XCTAssertEqual($0 as? LicenseError, expected)
            }
        }
    }

    func testMalformedSuccessIsNotAccepted() {
        for body in ["", "<html>captive portal</html>", #"{"id":""}"#] {
            XCTAssertThrowsError(try parse(200, body), body)
        }
    }

    func testRequestShapeHasNoAuthorization() throws {
        let configuration = try XCTUnwrap(LicenseConfiguration.sandbox)
        let request = try PolarLicenseProvider(configuration: configuration)
            .makeRequest(key: "RSNAP-TEST", label: "Test Mac")
        XCTAssertEqual(request.url?.absoluteString,
                       "https://sandbox-api.polar.sh/v1/customer-portal/license-keys/activate")
        XCTAssertEqual(request.httpMethod, "POST")
        XCTAssertNil(request.value(forHTTPHeaderField: "Authorization"))
        let body = try XCTUnwrap(request.httpBody)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: String])
        XCTAssertEqual(json, ["key": "RSNAP-TEST", "label": "Test Mac",
                              "organization_id": configuration.organizationID])
    }

    /// Port lokal tertutup: kegagalan koneksi nyata tanpa menyentuh jaringan luar.
    func testConnectionFailureIsReportedAsOffline() async throws {
        let base = try XCTUnwrap(URL(string: "https://127.0.0.1:1"))
        let provider = PolarLicenseProvider(configuration: LicenseConfiguration(
            apiBase: base, organizationID: "test", checkoutURL: base))
        do {
            _ = try await provider.activate(key: "RSNAP-TEST", label: "Test Mac")
            XCTFail("harus gagal")
        } catch {
            XCTAssertEqual(error as? LicenseError, .offline)
        }
    }
}
