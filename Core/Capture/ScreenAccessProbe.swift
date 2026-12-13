import CoreGraphics
import Foundation

/// `CGPreflightScreenCaptureAccess()` di-cache per proses: instance yang sedang berjalan tetap
/// melihat `false` setelah izin diberikan. Proses anak yang baru membaca status terkini.
enum ScreenAccessProbe {
    static let argument = "--check-screen-access"

    /// Dipanggil paling awal saat launch: instance anak hanya menjawab lewat exit code.
    static func exitIfRequested() {
        guard CommandLine.arguments.contains(argument) else { return }
        exit(CGPreflightScreenCaptureAccess() ? 0 : 1)
    }

    static func run() async -> Bool {
        guard let executable = Bundle.main.executableURL else { return false }
        return await withCheckedContinuation { continuation in
            let process = Process()
            process.executableURL = executable
            process.arguments = [argument]
            process.terminationHandler = { continuation.resume(returning: $0.terminationStatus == 0) }
            do {
                try process.run()
            } catch {
                process.terminationHandler = nil
                continuation.resume(returning: false)
            }
        }
    }
}
