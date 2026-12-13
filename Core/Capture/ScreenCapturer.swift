import CoreGraphics
import CoreVideo
import Foundation
import ScreenCaptureKit

/// Menangkap area terpilih pada resolusi piksel penuh, tanpa jendela milik RedactSnap.
enum ScreenCapturer {
    static func capture(_ request: CaptureRequest) async throws -> CGImage {
        // `onScreenWindowsOnly: false` agar app ini tetap terdaftar (dan bisa dikecualikan)
        // walau overlay sudah ditutup.
        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false)
        guard let display = content.displays.first(where: { $0.displayID == request.displayID }) else {
            throw CaptureError.displayNotFound
        }
        let ownPID = ProcessInfo.processInfo.processIdentifier
        let filter = SCContentFilter(
            display: display,
            excludingApplications: content.applications.filter { $0.processID == ownPID },
            exceptingWindows: []
        )

        let configuration = SCStreamConfiguration()
        configuration.sourceRect = request.sourceRect
        configuration.width = request.pixelWidth
        configuration.height = request.pixelHeight
        configuration.showsCursor = false
        configuration.pixelFormat = kCVPixelFormatType_32BGRA
        configuration.colorSpaceName = CGColorSpace.sRGB

        if #available(macOS 14, *), !forcesStreamCapture {
            configuration.captureResolution = .best
            return try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: configuration)
        }
        return try await StreamFrameGrabber().grab(filter: filter, configuration: configuration)
    }

    /// Hanya build Debug: menguji jalur macOS 13 di macOS yang lebih baru.
    private static var forcesStreamCapture: Bool {
        #if DEBUG
        return CommandLine.arguments.contains("--stream-capture")
        #else
        return false
        #endif
    }
}
