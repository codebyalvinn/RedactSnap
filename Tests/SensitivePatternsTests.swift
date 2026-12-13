import XCTest
@testable import RedactSnap

/// Semua nilai di sini palsu.
final class SensitivePatternsTests: XCTestCase {
    private func found(_ text: String) -> [String] {
        SensitivePatterns.matches(in: text).map { String(text[$0.range]) }
    }

    /// Tiap kasus: baris teks → token yang harus ditemukan, persis, dengan kategori itu.
    private func assertDetects(_ category: SensitiveCategory, _ cases: [(String, String)], line: UInt = #line) {
        for (text, token) in cases {
            let matches = SensitivePatterns.matches(in: text)
            XCTAssertEqual(matches.map { String(text[$0.range]) }, [token], text, line: line)
            XCTAssertEqual(matches.map(\.category), [category], text, line: line)
        }
    }

    private func assertIgnores(_ category: SensitiveCategory, _ texts: [String], line: UInt = #line) {
        for text in texts {
            XCTAssertFalse(SensitivePatterns.matches(in: text).contains { $0.category == category }, text, line: line)
        }
    }

    func testEmail() {
        assertDetects(.email, [
            ("Contact jane.doe@example.com today", "jane.doe@example.com"),
            ("from:ops+alerts@mail.example.co.id", "ops+alerts@mail.example.co.id"),
            ("<root_user%x@sub-domain.example.org>", "root_user%x@sub-domain.example.org"),
            ("A1@b2.io", "A1@b2.io"),
            ("Email: first-last@example.technology.", "first-last@example.technology")
        ])
        assertIgnores(.email, ["user@localhost", "meet @ 5pm", "@handle on social", "name@.com"])
    }

    func testAPIKey() {
        assertDetects(.apiKey, [
            ("OPENAI_KEY=sk-proj-Ab3dEf6hIj9kLm2n", "sk-proj-Ab3dEf6hIj9kLm2n"),
            ("token ghp_1234567890abcdefABCDEF", "ghp_1234567890abcdefABCDEF"),
            ("glpat-xYz12345AbCdEf", "glpat-xYz12345AbCdEf"),
            ("aws AKIAIOSFODNN7EXAMPLE", "AKIAIOSFODNN7EXAMPLE"),
            ("slack xoxb-123456789012-AbCdEf", "xoxb-123456789012-AbCdEf"),
            ("Authorization: Bearer abc.def-ghi_jkl123", "abc.def-ghi_jkl123"),
            ("secret 9fQ2mZ7xK1pL4vN8bT3cR6wY0aH5", "9fQ2mZ7xK1pL4vN8bT3cR6wY0aH5")
        ])
        assertIgnores(.apiKey, [
            "task-list for today",
            "internationalizationandlocalization",
            "release-notes-for-version-2026-final",
            "aaaaaaaaaaaaaaaaaaaaaaaaaaaa1",
            "Bearer of bad news",
            "short1a2b3c"
        ])
    }

    func testPhone() {
        assertDetects(.phone, [
            ("Call +62 812-3456-7890 now", "+62 812-3456-7890"),
            ("WA 081234567890", "081234567890"),
            ("+1 (415) 555-2671", "+1 (415) 555-2671"),
            ("Office (021) 555-12345", "(021) 555-12345"),
            ("US 415-555-2671", "415-555-2671"),
            ("+44 20 7946 0958", "+44 20 7946 0958")
        ])
        assertIgnores(.phone, ["Order 1234567", "2026-12-14 06:49", "version 0.1.2", "+62 12", "14/12/2026"])
    }

    func testCard() {
        assertDetects(.card, [
            ("4111 1111 1111 1111", "4111 1111 1111 1111"),
            ("card 4111-1111-1111-1111 ok", "4111-1111-1111-1111"),
            ("5555555555554444", "5555555555554444"),
            ("Amex 3782 822463 10005", "3782 822463 10005"),
            ("4222222222222", "4222222222222"),
            ("6011111111111117 exp 09 28", "6011111111111117"),
            ("4111 1111 1111 1111 123", "4111 1111 1111 1111")
        ])
        assertIgnores(.card, [
            "4111 1111 1111 1112",
            "1234567890123456",
            "0000 0000 0000 0000",
            "411111111111"
        ])
    }

    func testIPv4() {
        assertDetects(.ipv4, [
            ("server 192.168.1.10", "192.168.1.10"),
            ("10.0.0.1:8080", "10.0.0.1"),
            ("DNS 8.8.8.8.", "8.8.8.8"),
            ("255.255.255.0", "255.255.255.0"),
            ("ip=172.16.254.3,", "172.16.254.3")
        ])
        assertIgnores(.ipv4, ["999.1.1.1", "1.2.3", "1.2.3.4.5", "256.100.100.100", "version 12.4.1"])
    }

    func testLuhn() {
        XCTAssertTrue(SensitivePatterns.passesLuhn("4111111111111111"))
        XCTAssertFalse(SensitivePatterns.passesLuhn("4111111111111112"))
        XCTAssertFalse(SensitivePatterns.passesLuhn("4111 1111"))
        XCTAssertFalse(SensitivePatterns.passesLuhn(""))
    }

    func testMultipleFindingsInOneLineAreOrdered() {
        XCTAssertEqual(found("a@b.co from 10.0.0.1 or +62 812 3456 7890"), ["a@b.co", "10.0.0.1", "+62 812 3456 7890"])
    }
}
