import AppKit
import CoreGraphics

/// Pembungkus izin Screen Recording: preflight, request, buka System Settings, relaunch.
@MainActor
enum PermissionGate {
    static var isGranted: Bool { CGPreflightScreenCaptureAccess() }

    /// Memunculkan prompt sistem (hanya pertama kali) lalu membuka panel Screen Recording.
    static func requestAccess() {
        CGRequestScreenCaptureAccess()
        let settings = "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture"
        if let url = URL(string: settings) {
            NSWorkspace.shared.open(url)
        }
    }

    /// Meluncurkan instance baru, lalu menutup yang ini hanya bila peluncuran berhasil.
    static func relaunch() {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.createsNewApplicationInstance = true
        NSWorkspace.shared.openApplication(at: Bundle.main.bundleURL, configuration: configuration) { app, _ in
            guard app != nil else { return }
            Task { @MainActor in NSApp.terminate(nil) }
        }
    }
}
