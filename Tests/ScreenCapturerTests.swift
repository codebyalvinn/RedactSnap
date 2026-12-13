import XCTest
@testable import RedactSnap

/// Integrasi dengan ScreenCaptureKit asli. Dilewati bila izin Screen Recording belum diberikan.
@MainActor
final class ScreenCapturerTests: XCTestCase {
    func testOwnWindowsAreExcludedFromCapture() async throws {
        try XCTSkipUnless(PermissionGate.isGranted, "Screen Recording belum diizinkan")
        let screen = try XCTUnwrap(NSScreen.screens.first)
        let area = CGRect(x: screen.frame.minX + 100, y: screen.frame.minY + 100, width: 120, height: 80)

        let window = NSWindow(contentRect: area, styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.level = .screenSaver
        window.backgroundColor = NSColor(srgbRed: 1, green: 0, blue: 1, alpha: 1)
        window.orderFrontRegardless()
        defer { window.close() }
        try await Task.sleep(nanoseconds: 500_000_000)

        let request = try XCTUnwrap(CaptureRequest(selection: Selection(rect: area, screen: screen)))
        let image = try await ScreenCapturer.capture(request)

        XCTAssertEqual(image.width, Int(120 * screen.backingScaleFactor))
        XCTAssertEqual(image.height, Int(80 * screen.backingScaleFactor))
        let color = try XCTUnwrap(NSBitmapImageRep(cgImage: image).colorAt(x: image.width / 2, y: image.height / 2))
        let isMagenta = color.redComponent > 0.9 && color.greenComponent < 0.1 && color.blueComponent > 0.9
        XCTAssertFalse(isMagenta, "Jendela milik app ikut tertangkap")
    }
}
