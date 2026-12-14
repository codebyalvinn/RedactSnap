import XCTest
@testable import RedactSnap

final class RedactionPipelineTests: XCTestCase {
    private func fixture(_ name: String) throws -> CGImage {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: name, withExtension: "png"))
        return try XCTUnwrap(NSBitmapImageRep(data: Data(contentsOf: url))?.cgImage)
    }

    func testRedactedOutputNoLongerContainsSensitiveText() async throws {
        let result = try await RedactionPipeline.redact(fixture("sensitive"), scale: 2, timeout: 60)
        XCTAssertEqual(result.outcome, .redacted(count: 4))

        // Bukti terpenting: OCR pada hasil akhir (isi clipboard) tidak menemukan apa pun lagi.
        let pasted = try XCTUnwrap(NSBitmapImageRep(data: result.payload.png)?.cgImage)
        let remaining = try await TextRecognizer.recognize(in: pasted, timeout: 60)
        XCTAssertEqual(remaining.compactMap(\.category), [])
    }

    func testImageWithoutSecretsIsCopiedUnchanged() async throws {
        let image = try XCTUnwrap(OCRWarmUp.sampleImage())
        let result = try await RedactionPipeline.redact(image, scale: 1, timeout: 60)
        XCTAssertEqual(result.outcome, .nothingSensitive)
        XCTAssertTrue(result.image === image)
    }

    func testTimeoutReportsUnreadableSoUserIsWarned() async throws {
        let image = try fixture("fullscreen")
        let result = try await RedactionPipeline.redact(image, scale: 2, timeout: 0)
        XCTAssertEqual(result.outcome, .unreadable)
        XCTAssertTrue(HUDStatus.done(result.outcome).isWarning)
    }

    func testWarmUpSampleContainsText() async throws {
        let regions = try await TextRecognizer.recognize(in: XCTUnwrap(OCRWarmUp.sampleImage()), timeout: 60)
        XCTAssertFalse(regions.isEmpty)
    }

    func testOnlySuccessStatusesClaimCopied() {
        XCTAssertTrue(HUDStatus.done(.redacted(count: 3)).title.contains("3 redacted · Copied"))
        XCTAssertFalse(HUDStatus.done(.unreadable).title.contains("Copied"))
        XCTAssertTrue(HUDStatus.failed.title.contains("Nothing was copied"))
    }
}
