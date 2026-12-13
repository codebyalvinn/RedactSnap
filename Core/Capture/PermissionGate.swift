import AppKit
import CoreGraphics

/// Pembungkus izin Screen Recording: preflight, request, buka System Settings, relaunch.
@MainActor
enum PermissionGate {
    /// Status menurut proses ini; tidak berubah sampai relaunch.
    static var isGranted: Bool { CGPreflightScreenCaptureAccess() }

    /// Status terkini, dipakai saat menunggu pengguna menyalakan izin.
    static func checkGrantedNow() async -> Bool {
        if isGranted { return true }
        return await ScreenAccessProbe.run()
    }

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
